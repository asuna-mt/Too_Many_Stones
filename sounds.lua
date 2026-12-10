--
-- Sounds
--
-- TMS ships no sound files. Every helper forwards to xcompat, which hands back
-- the running game's own sounds (Minetest Game, Mineclonia/VoxeLibre, Hades
-- Revisited, Exile and others), or no sound in games xcompat doesn't know.
-- The too_many_stones.node_sound_* names stay so mods that used them keep working.

-- Asuna doesn't ship xcompat, so it is optional here. Without it, use Minetest
-- Game's sounds when the game has them (as Asuna does), or no sounds.
local sounds = minetest.global_exists("xcompat") and xcompat.sounds
if not sounds then
	sounds = {}
	local function silent(def) return def or {} end
	for _, kind in ipairs({"stone", "dirt", "sand", "gravel", "wood", "leaves",
			"glass", "ice", "metal", "water", "snow"}) do
		local name = "node_sound_" .. kind .. "_defaults"
		sounds[name] = minetest.global_exists("default") and default[name] or silent
	end
	sounds.node_sound_default = minetest.global_exists("default") and default.node_sound_defaults or silent
end

too_many_stones.node_sound_defaults        = sounds.node_sound_default
too_many_stones.node_sound_stone_defaults  = sounds.node_sound_stone_defaults
too_many_stones.node_sound_dirt_defaults   = sounds.node_sound_dirt_defaults
too_many_stones.node_sound_sand_defaults   = sounds.node_sound_sand_defaults
too_many_stones.node_sound_gravel_defaults = sounds.node_sound_gravel_defaults
too_many_stones.node_sound_wood_defaults   = sounds.node_sound_wood_defaults
too_many_stones.node_sound_leaves_defaults = sounds.node_sound_leaves_defaults
too_many_stones.node_sound_glass_defaults  = sounds.node_sound_glass_defaults
too_many_stones.node_sound_ice_defaults    = sounds.node_sound_ice_defaults
too_many_stones.node_sound_metal_defaults  = sounds.node_sound_metal_defaults
too_many_stones.node_sound_water_defaults  = sounds.node_sound_water_defaults
too_many_stones.node_sound_snow_defaults   = sounds.node_sound_snow_defaults
