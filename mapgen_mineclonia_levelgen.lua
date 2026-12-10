-- Mapgen for Mineclonia's own level generator (mcl_levelgen)
--
-- Mineclonia worlds that use the "singlenode" map generator are built by
-- mcl_levelgen, which ignores ores registered through the engine. This script
-- places TMS stones there through mcl_levelgen's ore feature instead.
--
-- It runs inside mcl_levelgen's own Lua environments, not the main one, so it
-- can't see the rest of TMS. It reads the ore list from mapgen_mineclonia.lua,
-- so both map generators always place the same stones in the same host rock at
-- the same depths, and in the biomes whose climate matches each ore's heat and
-- humidity range.
--
-- Not supported here: End stones (End biomes have no ore stage to join).
-- Worlds on any other map generator keep using mapgen_mineclonia.lua as before.
-- Switch this file off with too_many_stones.enable_mineclonia_levelgen.

local shared = core.ipc_get("too_many_stones:levelgen")
if not shared then
	return
end

------------------------------------------------------------------------
-- Collect the ore definitions from mapgen_mineclonia.lua
------------------------------------------------------------------------

local ores = {}

-- Run the file with a stand-in for the engine: ores are recorded instead of
-- registered, and there are no engine biomes to match, so each ore keeps its raw
-- heat and humidity range. The file queues its ores for when all mods have
-- loaded; that queue is run once the file has finished.
local queued = {}
-- The engine needs one ore per host rock, so mapgen_mineclonia.lua registers an
-- ore once for each rock in its list. mcl_levelgen can replace several rocks in
-- one placement, so those copies are merged back into one ore with a list of
-- rocks: the same amount of stone for far less work.
local function same_ore(a, b)
	for _, key in ipairs({"ore", "ore_type", "clust_scarcity", "clust_size",
			"clust_num_ores", "y_min", "y_max", "heat_min", "heat_max", "humidity_min", "humidity_max"}) do
		if a[key] ~= b[key] then
			return false
		end
	end
	return true
end

local function record(ore)
	local last = ores[#ores]
	if last and same_ore(last, ore) then
		table.insert(last.hosts, ore.wherein)
	else
		ore = table.copy(ore)
		ore.hosts = {ore.wherein}
		ores[#ores + 1] = ore
	end
end

local engine = setmetatable({
	registered_biomes = {},
	register_on_mods_loaded = function(func) queued[#queued + 1] = func end,
	register_lbm = function() end,
}, {__index = core})

local env = setmetatable({
	minetest = engine,
	core = engine,
	too_many_stones = {
		register_ore = record,
	},
}, {__index = _G})

local chunk = assert(loadfile(shared.modpath .. "/mapgen_mineclonia.lua"))
setfenv(chunk, env)
chunk()
for _, func in ipairs(queued) do
	func()
end

------------------------------------------------------------------------
-- Dimensions
------------------------------------------------------------------------

-- mcl_levelgen counts heights like Minecraft. The overworld's bottom is
-- y -128 in Luanti and -64 there; the Nether's bottom is mg_nether_min in
-- Luanti and 0 there.
local dimensions = {
	overworld = {
		offset = 64, min = -64, max = 319,
		density = 1,
		stage = mcl_levelgen.UNDERGROUND_ORES,
		anchor = "mcl_levelgen:ore_dirt",
		climate = true,
	},
	nether = {
		offset = -shared.nether_min, min = 0, max = 127,
		-- mcl_levelgen's Nether is mostly solid rock, so the engine amounts would
		-- give about five times the stone of other map generators
		density = 0.2,
		stage = mcl_levelgen.UNDERGROUND_DECORATION,
		anchor = "mcl_levelgen:ore_magma",
		climate = false,
	},
}

local function dimension_of(wherein)
	if wherein:find("^mcl_end:") then
		return nil
	elseif wherein:find("^mcl_nether:") or wherein:find("^mcl_blackstone:") then
		return dimensions.nether
	end
	return dimensions.overworld
end

-- The biomes of a dimension that can take ores: those whose ore stage holds the
-- feature the TMS ores are placed in front of.
for _, dim in pairs(dimensions) do
	dim.biomes = {}
	for name, def in pairs(mcl_levelgen.registered_biomes) do
		local features = def.features[dim.stage]
		if features and table.indexof(features, dim.anchor) ~= -1 then
			dim.biomes[#dim.biomes + 1] = {
				name = name,
				-- the same 0-100 scales as TMS's heat and humidity ranges
				heat = ((def.temperature or 0.5) + 0.7) / 2.7 * 100,
				humidity = (def.downfall or 0.5) * 100,
			}
		end
	end
	table.sort(dim.biomes, function(a, b) return a.name < b.name end)
end

local function matching_biomes(dim, ore)
	local list = {}
	for _, biome in ipairs(dim.biomes) do
		if not dim.climate or (
			biome.heat >= (ore.heat_min or -100) and
			biome.heat <= (ore.heat_max or 200) and
			biome.humidity >= (ore.humidity_min or -100) and
			biome.humidity <= (ore.humidity_max or 200)
		) then
			list[#list + 1] = biome.name
		end
	end
	return list
end

------------------------------------------------------------------------
-- Turn each ore into a placement recipe
------------------------------------------------------------------------

local floor = math.floor

for _, dim in pairs(dimensions) do
	dim.ores = {}
end

for _, ore in ipairs(ores) do
	-- the host rocks this game has, all in one dimension
	local dim, substitutions = nil, {}
	for _, host in ipairs(ore.hosts) do
		local host_dim = dimension_of(host)
		if host_dim and core.registered_nodes[host] and (dim == nil or dim == host_dim) then
			dim = host_dim
			-- No param2: the lapis marker (see lapis_pyrite.lua) is for the
			-- engine's ores; mcl_levelgen places its features after that pass.
			substitutions[#substitutions + 1] = {
				target = host,
				replacement = ore.ore,
			}
		end
	end

	local y_min = dim and math.max(ore.y_min + dim.offset, dim.min)
	local y_max = dim and math.min(ore.y_max + dim.offset, dim.max)
	local biomes = {}
	if dim and core.registered_nodes[ore.ore] and y_min <= y_max then
		for _, name in ipairs(matching_biomes(dim, ore)) do
			biomes[name] = true
		end
	end

	if next(biomes) then
		-- mcl_levelgen's ore size is roughly the number of blocks in a cluster.
		-- Its clusters are denser than engine blobs, and placing them in Lua costs
		-- time per block, so clusters are a quarter of the clust_size cube.
		local size = ore.ore_type == "blob"
			and math.max(6, floor(ore.clust_size ^ 3 / 4))
			or (ore.clust_num_ores or 8)

		dim.ores[#dim.ores + 1] = {
			-- The engine places one cluster per clust_scarcity nodes; place as
			-- many per 16x16 column over the ore's height range. A fraction
			-- becomes a chance of one more cluster.
			per_column = 16 * 16 * (y_max - y_min + 1) / ore.clust_scarcity * dim.density,
			y_min = y_min,
			height = y_max - y_min + 1,
			biomes = biomes,
			cfg = {
				feature = "mcl_levelgen:ore",
				discard_chance_on_air_exposure = 0.0,
				size = size,
				substitutions = mcl_levelgen.construct_ore_substitution_list(substitutions),
			},
		}
	end
end

------------------------------------------------------------------------
-- One feature per dimension places all TMS ores
------------------------------------------------------------------------

-- mcl_levelgen orders every biome's features when it starts, and that takes
-- far too long once dozens of features are spread over different sets of
-- biomes. So TMS adds a single feature to every biome of a dimension, and that
-- feature places each ore itself, checking at each spot that the biome suits it.

local index_biome = mcl_levelgen.index_biome

mcl_levelgen.register_feature("too_many_stones:ores", {
	place = function(_, x, _, z, cfg, rng)
		local ore_feature = mcl_levelgen.registered_features["mcl_levelgen:ore"]
		local placed = false
		for _, ore in ipairs(cfg.ores) do
			local n = floor(ore.per_column)
			if rng:next_float() < ore.per_column - n then
				n = n + 1
			end
			for _ = 1, n do
				local px = x + rng:next_within(16)
				local py = ore.y_min + rng:next_within(ore.height)
				local pz = z + rng:next_within(16)
				if ore.biomes[index_biome(px, py, pz)] then
					placed = ore_feature:place(px, py, pz, ore.cfg, rng) or placed
				end
			end
		end
		return placed
	end,
})

for name, dim in pairs(dimensions) do
	if #dim.ores > 0 and #dim.biomes > 0 then
		local id = "too_many_stones:ores_" .. name
		mcl_levelgen.register_configured_feature(id, {
			feature = "too_many_stones:ores",
			ores = dim.ores,
		})
		mcl_levelgen.register_placed_feature(id, {
			configured_feature = id,
			placement_modifiers = {},
		})
		local biome_names = {}
		for _, biome in ipairs(dim.biomes) do
			biome_names[#biome_names + 1] = biome.name
		end
		mcl_levelgen.generate_feature(id, dim.anchor, biome_names, dim.stage)
	end
end
