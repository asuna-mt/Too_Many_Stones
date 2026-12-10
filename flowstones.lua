-- Flowstones: stalactites and stalagmites for the calcite-like stones.
--
-- A column is drawn in sections, counted from its open tip toward the end it
-- is attached to (Joe's spec from Voxpana): 1 block: 4; 2: 4, 3; 3: 4, 3, 2;
-- 4: 4, 3, 2, 1; 5: 4, 3, 2, 2, 1, and section 2 repeats for longer columns.
-- 1 is the broad root, 4 the point. When a stalactite's tip touches a
-- stalagmite's tip, both draw the junction instead, so they read as one fused
-- column. Every place, dig, fall or growth step lays the column out again.
--
-- With water sitting on the block a stalactite hangs from, it slowly grows
-- longer and drips stalagmites onto the floor below, until the two meet.

local S = minetest.get_translator("too_many_stones")

local stones = {
	-- stone name,        description key
	{"calcite",           "Calcite"},
	{"calcite_grey",      "Grey Calcite"},
	{"calcite_orange",    "Orange Calcite"},
	{"geyserite",         "Geyserite"},
	{"limestone_blue",    "Blue Limestone"},
	{"limestone_white",   "White Limestone"},
	{"travertine",        "Travertine"},
	{"travertine_yellow", "Yellow Travertine"},
}

local KINDS = {
	-- the tip points this way; the attached end is the other way
	stalactite = {tip = -1, other = "stalagmite"},
	stalagmite = {tip = 1, other = "stalactite"},
}
local SECTIONS = {"1", "2", "3", "4", "joined"}

-- Half-width of each section in 1/16ths, from the drawn pixels
local half_width = {["1"] = 7, ["2"] = 6, ["3"] = 5, ["4"] = 3, joined = 3}

-- Luanti 5.8 added "attached to the node above" (attached_node = 4). Older
-- engines read 4 as "attached below" and would drop every stalactite, so it
-- is only used where it exists.
local function engine_at_least(major, minor)
	local v = minetest.get_version and minetest.get_version().string or "0.0"
	local a, b = v:match("^(%d+)%.(%d+)")
	a, b = tonumber(a) or 0, tonumber(b) or 0
	return a > major or (a == major and b >= minor)
end
local can_attach = engine_at_least(5, 8)

local function node_name(stone, kind, section)
	return "too_many_stones:" .. stone .. "_" .. kind .. "_" .. section
end

-- name -> {stone = ..., kind = ..., section = ...}
local info = {}

------------------------------------------------------------------------
-- Column layout
------------------------------------------------------------------------

-- Section for the i-th block counted from the tip, in a column n long
local function section_for(i, n)
	if i == 1 then return "4" end
	if i == 2 then return "3" end
	if i == n and n >= 4 then return "1" end
	return "2"
end
too_many_stones.flowstone_section_for = section_for

local function step(pos, dy)
	return {x = pos.x, y = pos.y + dy, z = pos.z}
end

-- Every block of the column through pos, listed from the tip to the attached end
local function column_cells(pos)
	local here = info[minetest.get_node(pos).name]
	if not here then return nil end
	local k = KINDS[here.kind]
	local tip = pos
	while true do
		local nxt = step(tip, k.tip)
		local f = info[minetest.get_node(nxt).name]
		if not (f and f.stone == here.stone and f.kind == here.kind) then break end
		tip = nxt
	end
	local cells, p = {}, tip
	while true do
		local f = info[minetest.get_node(p).name]
		if not (f and f.stone == here.stone and f.kind == here.kind) then break end
		cells[#cells + 1] = p
		p = step(p, -k.tip)
	end
	return cells, here
end

-- Is the block past this tip the tip of a column pointing back at it?
local function meets_opposite(tip_pos, kind)
	local k = KINDS[kind]
	local f = info[minetest.get_node(step(tip_pos, k.tip)).name]
	return f ~= nil and f.kind == k.other
end

local relayout
relayout = function(pos, no_partner)
	local cells, here = column_cells(pos)
	if not cells or #cells == 0 then return end
	local n = #cells
	local fused = meets_opposite(cells[1], here.kind)
	for i, p in ipairs(cells) do
		local section = (i == 1 and fused) and "joined" or section_for(i, n)
		local want = node_name(here.stone, here.kind, section)
		if minetest.get_node(p).name ~= want then
			minetest.swap_node(p, {name = want})
		end
	end
	-- the column on the other side of the tip may have just gained or lost a partner
	if not no_partner then
		local partner = step(cells[1], KINDS[here.kind].tip)
		if info[minetest.get_node(partner).name] then
			relayout(partner, true)
		end
	end
end
too_many_stones.flowstone_relayout = relayout

local function relayout_neighbours(pos)
	for _, dy in ipairs({1, -1}) do
		local p = step(pos, dy)
		if info[minetest.get_node(p).name] then
			relayout(p)
		end
	end
end

------------------------------------------------------------------------
-- Nodes
------------------------------------------------------------------------

local function box(section)
	local w = half_width[section] / 16
	return {type = "fixed", fixed = {-w, -0.5, -w, w, 0.5, w}}
end

for _, entry in ipairs(stones) do
	local stone, desc = entry[1], entry[2]
	local stone_def = minetest.registered_nodes["too_many_stones:" .. stone]
	local alpha = stone_def and stone_def.use_texture_alpha == "blend" and "blend" or "clip"
	local group = "tms_flowstone_" .. stone

	for kind, k in pairs(KINDS) do
		local item = node_name(stone, kind, "4")
		for _, section in ipairs(SECTIONS) do
			local file = section == "joined" and "junction" or section
			local texture = "tms_" .. stone .. "_flowstone_" .. file .. ".png"
			if kind == "stalagmite" then
				texture = texture .. "^[transformFY"
			end
			local groups = {cracky = 3, stone = 1, [group] = 1, tms_flowstone = 1}
			if can_attach then
				groups.attached_node = kind == "stalactite" and 4 or 3
			end
			if section ~= "4" then
				groups.not_in_creative_inventory = 1
			end
			local name = node_name(stone, kind, section)
			info[name] = {stone = stone, kind = kind, section = section}
			minetest.register_node(name, {
				description = S(desc .. (kind == "stalagmite" and " Stalagmite" or " Stalactite")),
				drawtype = "plantlike",
				tiles = {texture},
				inventory_image = texture,
				wield_image = texture,
				use_texture_alpha = alpha,
				paramtype = "light",
				sunlight_propagates = true,
				is_ground_content = true,
				selection_box = box(section),
				collision_box = box(section),
				groups = groups,
				drop = item,
				sounds = too_many_stones.node_sound_stone_defaults(),
				-- a stalactite only goes under a block, a stalagmite only on top of one
				on_place = function(itemstack, placer, pointed_thing)
					if pointed_thing.type ~= "node" then return itemstack end
					local under_def = minetest.registered_nodes[minetest.get_node(pointed_thing.under).name]
					if under_def and under_def.on_rightclick and not (placer and placer:get_player_control().sneak) then
						return under_def.on_rightclick(pointed_thing.under, minetest.get_node(pointed_thing.under), placer, itemstack, pointed_thing)
					end
					if pointed_thing.above.y - pointed_thing.under.y ~= k.tip then
						return itemstack
					end
					return minetest.item_place_node(itemstack, placer, pointed_thing)
				end,
				after_place_node = function(pos)
					relayout(pos)
				end,
				-- runs for digging, falling off and being replaced alike
				on_destruct = function(pos)
					minetest.after(0, relayout_neighbours, pos)
				end,
			})
		end
	end

	if too_many_stones.enabled("crafting") then
		-- Any two pieces of a flowstone turn back into one block of its stone
		minetest.register_craft({
			type = "shapeless",
			output = "too_many_stones:" .. stone,
			recipe = {"group:" .. group, "group:" .. group},
		})
		-- Chip a point off a block of the stone, to start a flowstone farm
		if too_many_stones.material("flint") then
			minetest.register_craft({
				type = "shapeless",
				output = node_name(stone, "stalactite", "4"),
				recipe = {"too_many_stones:" .. stone, too_many_stones.material("flint")},
			})
		end
		-- Turn a point over to make the other kind
		minetest.register_craft({
			type = "shapeless",
			output = node_name(stone, "stalagmite", "4"),
			recipe = {node_name(stone, "stalactite", "4")},
		})
		minetest.register_craft({
			type = "shapeless",
			output = node_name(stone, "stalactite", "4"),
			recipe = {node_name(stone, "stalagmite", "4")},
		})
	end
end

------------------------------------------------------------------------
-- Growth
------------------------------------------------------------------------

if minetest.settings:get_bool("too_many_stones.flowstone_growth", true) then
	-- the blocks a stalactite of each stone can hang from and still grow
	local feeds = {}
	for _, entry in ipairs(stones) do
		local set = {}
		for _, suffix in ipairs({"", "_cobble", "_block", "_brick", "_cracked_brick"}) do
			set["too_many_stones:" .. entry[1] .. suffix] = true
		end
		feeds[entry[1]] = set
	end

	-- Longest a growing stalactite gets, and how far below its tip it looks for a floor
	local MAX_LENGTH = 12
	local MAX_DRIP = 24

	local function is_water(name)
		return minetest.get_item_group(name, "water") > 0
	end

	local function is_floor(name)
		if info[name] then return false end
		local def = minetest.registered_nodes[name]
		return def ~= nil and def.walkable ~= false and
			(def.drawtype == nil or def.drawtype == "normal" or def.drawtype == "glasslike"
				or def.drawtype == "glasslike_framed" or def.drawtype == "allfaces")
	end

	local function grow_into(pos, stone, kind)
		minetest.set_node(pos, {name = node_name(stone, kind, "4")})
		relayout(pos)
	end

	local stalactite_names = {}
	for name, f in pairs(info) do
		if f.kind == "stalactite" then stalactite_names[#stalactite_names + 1] = name end
	end

	minetest.register_abm({
		label = "Too Many Stones flowstone growth",
		nodenames = stalactite_names,
		interval = 61,
		chance = 8,
		catch_up = false,
		action = function(pos, node)
			local f = info[node.name]
			-- only the attached end of a column decides
			local above = step(pos, 1)
			local above_name = minetest.get_node(above).name
			if info[above_name] then return end
			if not feeds[f.stone][above_name] then return end
			if not is_water(minetest.get_node(step(pos, 2)).name) then return end

			local cells = column_cells(pos)
			local below_tip = step(cells[1], -1)
			if minetest.get_node(below_tip).name ~= "air" then return end

			-- Only grow over a floor: with nothing within reach (a Skyblock void,
			-- a huge cavern) the stalactite would otherwise grow down forever.
			local spot, floor_stone
			local p = below_tip
			for _ = 1, MAX_DRIP do
				local q = step(p, -1)
				local qn = minetest.get_node(q).name
				if qn ~= "air" then
					local qf = info[qn]
					if qf and qf.kind == "stalagmite" then
						-- grow the stalagmite already standing here
						spot, floor_stone = p, qf.stone
					elseif is_floor(qn) then
						spot, floor_stone = p, f.stone
					end
					break
				end
				p = q
			end
			if not spot then return end

			if math.random() < 0.5 and #cells < MAX_LENGTH then
				-- lengthen the stalactite
				if not minetest.is_protected(below_tip, "") then
					grow_into(below_tip, f.stone, "stalactite")
				end
			elseif not minetest.is_protected(spot, "") then
				-- drip: build up a stalagmite on the floor under the tip
				grow_into(spot, floor_stone, "stalagmite")
			end
		end,
	})
end

------------------------------------------------------------------------
-- Mapgen
------------------------------------------------------------------------

if not too_many_stones.enabled("mapgen") then
	return
end

-- How often each length appears on a matching ceiling or floor
local fill = {0.04, 0.03, 0.02, 0.01}
-- Flowstones are cave features: keep them off exposed outcrops and overhangs
local MAX_Y = -16

local function column_schematic(stone, kind, len)
	local data = {}
	for i = 1, len do
		-- schematic rows go bottom to top
		local from_tip = kind == "stalactite" and i or (len - i + 1)
		data[i] = {name = node_name(stone, kind, section_for(from_tip, len))}
	end
	return {size = {x = 1, y = len, z = 1}, data = data}
end

local stalactite_decos, stalagmite_decos = {}, {}

minetest.register_on_mods_loaded(function()
	for n, entry in ipairs(stones) do
		local stone = entry[1]
		for len = 1, 4 do
			local name = "too_many_stones:" .. stone .. "_stalactite_" .. len
			stalactite_decos[#stalactite_decos + 1] = name
			minetest.register_decoration({
				name = name,
				deco_type = "schematic",
				place_on = {"too_many_stones:" .. stone},
				flags = "all_ceilings",
				fill_ratio = fill[len],
				sidelen = 8,
				seed = 7100 + n * 10 + len,
				y_min = -31000,
				y_max = MAX_Y,
				schematic = column_schematic(stone, "stalactite", len),
			})
			stalagmite_decos[#stalagmite_decos + 1] = "too_many_stones:" .. stone .. "_stalagmite_" .. len
			minetest.register_decoration({
				name = "too_many_stones:" .. stone .. "_stalagmite_" .. len,
				deco_type = "schematic",
				place_on = {"too_many_stones:" .. stone},
				flags = "all_floors",
				fill_ratio = fill[len],
				sidelen = 8,
				seed = 7200 + n * 10 + len,
				y_min = -31000,
				y_max = MAX_Y,
				schematic = column_schematic(stone, "stalagmite", len),
			})
		end
	end
end)

-- Joining at generation time: follow each new stalactite to its tip. Where a
-- stalagmite's tip touches it, or stands one block below, the two become one
-- fused column; where the tip hangs one block over bare floor, a one-block
-- stalagmite rises to meet it. Tips that simply rest on the floor stay tips.
local ids, mite_ids = {}, {}
local cid = minetest.get_content_id
local ids_of = {} -- stone -> kind -> section -> content id
local stone_of_id, kind_of_id = {}, {}
local air

minetest.register_on_mods_loaded(function()
	-- gen notify is keyed by decoration index, which only get_decoration_id gives
	for _, name in ipairs(stalactite_decos) do
		local id = minetest.get_decoration_id(name)
		if id then ids[#ids + 1] = id end
	end
	for _, name in ipairs(stalagmite_decos) do
		local id = minetest.get_decoration_id(name)
		if id then mite_ids[#mite_ids + 1] = id end
	end
	if #ids == 0 then return end
	-- Keep whatever notifications the game already asked for (Mineclonia uses them too)
	local flags, deco_ids = minetest.get_gen_notify()
	if type(flags) == "table" then
		flags.decoration = true
	else
		flags = (flags and flags ~= "") and (flags .. ",decoration") or "decoration"
	end
	deco_ids = deco_ids or {}
	for _, id in ipairs(ids) do deco_ids[#deco_ids + 1] = id end
	for _, id in ipairs(mite_ids) do deco_ids[#deco_ids + 1] = id end
	minetest.set_gen_notify(flags, deco_ids)

	for _, entry in ipairs(stones) do
		local s = entry[1]
		ids_of[s] = {}
		for kind in pairs(KINDS) do
			ids_of[s][kind] = {}
			for _, section in ipairs(SECTIONS) do
				local c = cid(node_name(s, kind, section))
				ids_of[s][kind][section] = c
				stone_of_id[c], kind_of_id[c] = s, kind
			end
		end
	end
	air = cid("air")
end)

-- A full, solid block that a column can stand on
local floor_cache = {}
local function is_floor_id(id)
	local v = floor_cache[id]
	if v == nil then
		local def = minetest.registered_nodes[minetest.get_name_from_content_id(id)]
		v = def ~= nil and def.walkable ~= false and not kind_of_id[id] and
			(def.drawtype == nil or def.drawtype == "normal" or def.drawtype == "glasslike"
				or def.drawtype == "glasslike_framed" or def.drawtype == "allfaces")
		floor_cache[id] = v
	end
	return v
end

-- Lay out a column held as voxel indices from tip to attached end
local function layout_vm(data, cells, stone, kind, fused)
	for i, vi in ipairs(cells) do
		local section = (i == 1 and fused) and "joined" or section_for(i, #cells)
		data[vi] = ids_of[stone][kind][section]
	end
end

-- Registered at load time: Mineclonia's on_generated wrapper needs the mod name
minetest.register_on_generated(function(minp, maxp)
	if #ids == 0 then return end
	local notify = minetest.get_mapgen_object("gennotify")
	local spots = {}
	local any = false
	for _, id in ipairs(ids) do
		local list = notify["decoration#" .. id]
		if list then
			for _, pos in ipairs(list) do spots[#spots + 1] = pos end
			any = true
		end
	end
	for _, id in ipairs(mite_ids) do
		if notify["decoration#" .. id] then any = true end
	end
	if not any then return end

	local vm, emin, emax = minetest.get_mapgen_object("voxelmanip")
	local area = VoxelArea:new{MinEdge = emin, MaxEdge = emax}
	local data = vm:get_data()
	local ys = area.ystride
	local changed = false

	-- collect a column from its tip upward (stalactite) or downward (stalagmite)
	local function collect(tip, stone, kind, dir)
		local cells, vi = {}, tip
		while area:containsi(vi) and stone_of_id[data[vi]] == stone and kind_of_id[data[vi]] == kind do
			cells[#cells + 1] = vi
			vi = vi + dir * ys
		end
		return cells
	end

	for _, pos in ipairs(spots) do
		-- the stalactite's tip is a few blocks below the reported ceiling
		for dy = -1, 6 do
			local p = {x = pos.x, y = pos.y - dy, z = pos.z}
			if not area:containsp(p) then break end
			local i = area:indexp(p)
			local stone = stone_of_id[data[i]]
			if stone and kind_of_id[data[i]] == "stalactite" then
				local below = i - ys
				if area:containsi(below) and kind_of_id[data[below]] == "stalactite" then
					-- not the tip yet, keep going down
				else
					local two = below - ys
					local tite = collect(i, stone, "stalactite", 1)
					if area:containsi(below) and kind_of_id[data[below]] == "stalagmite" then
						-- tip on tip
						local mstone = stone_of_id[data[below]]
						layout_vm(data, tite, stone, "stalactite", true)
						layout_vm(data, collect(below, mstone, "stalagmite", -1), mstone, "stalagmite", true)
						changed = true
					elseif area:containsi(two) and data[below] == air and kind_of_id[data[two]] == "stalagmite" then
						-- one block apart: the stalactite grows one longer to meet it
						local mstone = stone_of_id[data[two]]
						table.insert(tite, 1, below)
						layout_vm(data, tite, stone, "stalactite", true)
						layout_vm(data, collect(two, mstone, "stalagmite", -1), mstone, "stalagmite", true)
						changed = true
					elseif area:containsi(two) and data[below] == air and is_floor_id(data[two]) then
						-- one block over bare floor: a short stalagmite rises to meet it
						layout_vm(data, tite, stone, "stalactite", true)
						data[below] = ids_of[stone].stalagmite.joined
						changed = true
					end
					break
				end
			end
		end
	end

	-- A schematic only fills air, so a column in a cave lower than itself is
	-- cut short. Lay out every reported column again so its sections match its
	-- real length. Stalactites were laid out above when they joined; redo the
	-- rest, and every stalagmite.
	local function relay(start, kind)
		local stone = stone_of_id[data[start]]
		local tipdir = KINDS[kind].tip
		local tip = start
		while area:containsi(tip + tipdir * ys) and stone_of_id[data[tip + tipdir * ys]] == stone
				and kind_of_id[data[tip + tipdir * ys]] == kind do
			tip = tip + tipdir * ys
		end
		local cells = collect(tip, stone, kind, -tipdir)
		local past = tip + tipdir * ys
		local fused = area:containsi(past) and kind_of_id[data[past]] ~= nil and kind_of_id[data[past]] ~= kind
		for i, vi in ipairs(cells) do
			local section = (i == 1 and fused) and "joined" or section_for(i, #cells)
			local want = ids_of[stone][kind][section]
			if data[vi] ~= want then data[vi] = want; changed = true end
		end
	end
	local function relay_spots(list_ids, kind)
		for _, id in ipairs(list_ids) do
			for _, pos in ipairs(notify["decoration#" .. id] or {}) do
				-- nearest first, so a column in another cave below isn't taken for it
				for n = 0, 12 do
					local dy = (n % 2 == 0) and n / 2 or -(n + 1) / 2
					local p = {x = pos.x, y = pos.y + dy, z = pos.z}
					if area:containsp(p) then
						local i = area:indexp(p)
						if kind_of_id[data[i]] == kind then relay(i, kind) break end
					end
				end
			end
		end
	end
	relay_spots(ids, "stalactite")
	relay_spots(mite_ids, "stalagmite")

	if changed then
		vm:set_data(data)
		vm:calc_lighting()
		vm:write_to_map()
	end
end)
