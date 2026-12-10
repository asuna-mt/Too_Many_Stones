-- Luanti mod: Too Many Stones
-- See README.md for licensing and other information.

-- Definitions made by this mod that other mods can use too
too_many_stones = {}

local modpath = minetest.get_modpath("too_many_stones")

-- Feature switches, set in the main menu (Settings > Mods > Too Many Stones).
-- See settingtypes.txt. Everything defaults to on.
function too_many_stones.enabled(feature)
	return minetest.settings:get_bool("too_many_stones.enable_" .. feature, true)
end
local enabled = too_many_stones.enabled

-- Crafting materials for the running game, through xcompat. Current Mineclonia
-- renamed its dyes (light grey is "silver", light green is "lime"), which
-- xcompat's table predates, so fix those two up when the new names exist
-- (mcl_dyes is an optional dependency, so it has loaded by now).
-- Returns nil when the game lacks the item: in games xcompat doesn't know it falls
-- back to Minetest Game's names, which would make recipes that eat stones and
-- give unknown items.
local loaded_first = {default = true, dye = true, mcl_dyes = true}

-- Asuna doesn't ship xcompat, so it is optional here. Without it, use
-- Minetest Game's items, which is what xcompat would pick in Asuna anyway.
local materials = minetest.global_exists("xcompat") and xcompat.materials or setmetatable({
	sand = "default:sand",
	gravel = "default:gravel",
	flint = "default:flint",
	glass = "default:glass",
	torch = "default:torch",
	clay_lump = "default:clay_lump",
	coal_lump = "default:coal_lump",
	iron_lump = "default:iron_lump",
	obsidian = "default:obsidian",
	stone = "default:stone",
}, {__index = function(_, key)
	local colour = key:match("^dye_(.+)$")
	return colour and "dye:" .. colour or nil
end})

function too_many_stones.material(key)
	if key == "dye_grey" and minetest.registered_items["mcl_dyes:silver"] then
		return "mcl_dyes:silver"
	elseif key == "dye_green" and minetest.registered_items["mcl_dyes:lime"] then
		return "mcl_dyes:lime"
	end
	local name = materials[key]
	local mod = type(name) == "string" and name:match("^([%w_]+):")
	if not mod or not minetest.get_modpath(mod) then
		return nil
	end
	-- Mods TMS depends on have loaded already, so a missing item really is missing
	-- (some games ship a trimmed "default" without flint, glass or obsidian).
	-- Other game mods may load later, so for those the mod being present is enough.
	if minetest.registered_items[name] or not loaded_first[mod] then
		return name
	end
end

-- True if a definition names a TMS node that a switched-off feature never registered.
local function names_missing_node(value)
	if type(value) == "string" then
		local name = value:match("^(too_many_stones:[%w_]+)")
		return name ~= nil and not minetest.registered_items[name]
	elseif type(value) == "table" then
		for _, v in pairs(value) do
			if names_missing_node(v) then return true end
		end
	end
	return false
end

-- Used by the mapgen files, which register their ores once all mods are loaded.
function too_many_stones.register_ore(ore)
	if not names_missing_node({ore.ore, ore.wherein}) then
		minetest.register_ore(ore)
	end
end

-- Blocks
dofile(modpath .. "/sounds.lua")
dofile(modpath .. "/nodes.lua")
if enabled("glowing") then
	dofile(modpath .. "/nodes_glowing.lua")
end
if enabled("crystals") then
	dofile(modpath .. "/nodes_crystal.lua")
end
if enabled("flowstones") then
	dofile(modpath .. "/flowstones.lua")
end

-- Recipes. Skip any recipe that uses or makes a block from a switched-off feature.
if enabled("crafting") then
	local register_craft = minetest.register_craft
	minetest.register_craft = function(def)
		if not names_missing_node(def) then
			return register_craft(def)
		end
	end
	dofile(modpath .. "/crafting.lua")
	dofile(modpath .. "/crafting_cross.lua")
	minetest.register_craft = register_craft
end

-- Game detection and mapgen loading
if enabled("mapgen") then
	if minetest.get_modpath("default") then
		-- Minetest Game
		dofile(modpath .. "/mapgen_default.lua")
	elseif minetest.get_modpath("base_earth") then
		-- Minebase (deprecated)
		dofile(modpath .. "/mapgen_minebase.lua")
	elseif minetest.get_modpath("mcl_levelgen") then
		-- Mineclonia (has mcl_levelgen, check before mcl_biomes)
		dofile(modpath .. "/mapgen_mineclonia.lua")
		-- Worlds on singlenode are built by Mineclonia's own level generator
		if enabled("mineclonia_levelgen") and mcl_levelgen and mcl_levelgen.register_levelgen_script then
			minetest.ipc_set("too_many_stones:levelgen", {
				modpath = modpath,
				nether_min = mcl_vars.mg_nether_min,
			})
			mcl_levelgen.register_levelgen_script(modpath .. "/mapgen_mineclonia_levelgen.lua")
		end
	elseif minetest.get_modpath("mcl_biomes") then
		-- VoxeLibre
		dofile(modpath .. "/mapgen_voxelibre.lua")
	else
		-- Generic fallback for other games
		dofile(modpath .. "/mapgen_fallback.lua")
	end
	dofile(modpath .. "/lapis_pyrite.lua")
end

if enabled("walls") then
	dofile(modpath .. "/wall.lua")
end
if enabled("stairs") then
	dofile(modpath .. "/stairs.lua")
end
-- Geodes are lined with budding stones, so they need crystals too
if enabled("geodes") and enabled("crystals") then
	dofile(modpath .. "/geodes.lua")
	dofile(modpath .. "/geodes_lib.lua")
end
