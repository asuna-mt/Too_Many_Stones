-- Swap a fraction of freshly generated lapis lazuli for pyrite, as terrain is generated.
-- The mapgen files place lapis with param2 = 1 to mark it as new. This file runs
-- in the map generator's own thread (Luanti 5.9 and newer) or, on older engines,
-- from lapis_pyrite.lua in the main thread; it gets the chunk's VoxelManip either way.

local c_lapis = core.get_content_id("too_many_stones:lapis_lazuli")
local c_pyrite = core.get_content_id("too_many_stones:pyrite")

local data, param2_data = {}, {}

function too_many_stones_lapis_to_pyrite(vm, minp, maxp)
	local emin, emax = vm:get_emerged_area()
	local area = VoxelArea:new({MinEdge = emin, MaxEdge = emax})
	vm:get_data(data)
	local changed = false
	for z = minp.z, maxp.z do
		for y = minp.y, maxp.y do
			local vi = area:index(minp.x, y, z)
			for x = minp.x, maxp.x do
				if data[vi] == c_lapis then
					if not changed then
						vm:get_param2_data(param2_data)
						changed = true
					end
					if param2_data[vi] == 1 then
						param2_data[vi] = 0
						if (x ^ 2 + y * 2 + z) % 17 == 4 then
							data[vi] = c_pyrite
						end
					end
				end
				vi = vi + 1
			end
		end
	end
	if changed then
		vm:set_data(data)
		vm:set_param2_data(param2_data)
	end
	return changed
end

if core.save_gen_notify then
	-- mapgen thread: the VoxelManip is written back by the engine
	core.register_on_generated(function(vm, minp, maxp)
		too_many_stones_lapis_to_pyrite(vm, minp, maxp)
	end)
end
