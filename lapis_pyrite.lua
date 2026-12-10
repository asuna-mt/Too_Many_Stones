-- Some lapis lazuli turns into pyrite as it generates (see lapis_pyrite_mapgen.lua).
-- This used to be an LBM that looked at every lapis block each time an area loaded,
-- which showed up as lag on servers; now each chunk is checked once, when it's made.

local modpath = minetest.get_modpath("too_many_stones")

if minetest.register_mapgen_script then
	minetest.register_mapgen_script(modpath .. "/lapis_pyrite_mapgen.lua")
else
	-- Luanti older than 5.9: do it in the main thread
	dofile(modpath .. "/lapis_pyrite_mapgen.lua")
	minetest.register_on_generated(function(minp, maxp)
		local vm = minetest.get_mapgen_object("voxelmanip")
		if too_many_stones_lapis_to_pyrite(vm, minp, maxp) then
			vm:write_to_map(false)
		end
	end)
end
