--
-- Sounds
--
-- TMS ships no sound files. Every helper forwards to xcompat, which hands back
-- the running game's own sounds (Minetest Game, Mineclonia/VoxeLibre, Hades
-- Revisited, Exile and others), or no sound in games xcompat doesn't know.
-- The too_many_stones.node_sound_* names stay so mods that used them keep working.

local sounds = xcompat.sounds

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
