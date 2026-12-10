-- Cross recipes: every TMS stone can be made, starting from the game's own stone.
-- Eight stones around one material make eight of another stone, the same
-- shape as the agate, granite and quartz recipes. The tree roughly follows
-- geology: limestone leads to travertine and calcite, andesite to the
-- minerals that crystallise in it, iron ore to the other ore minerals.
-- The granite, quartz, opal, agate and glow stone families then open up
-- through their own dye recipes. It is meant for Skyblock and similar maps
-- where nothing generates; digging is always the cheaper way.

local m = setmetatable({}, {__index = function(_, key) return too_many_stones.material(key) end})

local function cross(child, parent, material)
	if not parent or not material then return end
	minetest.register_craft({
		output = "too_many_stones:" .. child .. " 8",
		recipe = {
			{parent, parent, parent},
			{parent, material, parent},
			{parent, parent, parent},
		},
	})
end

local function tms(name) return "too_many_stones:" .. name end

-- Entry: the game's own stone around a common material
cross("limestone_white", m.stone, m.sand)
cross("andesite", m.stone, m.gravel)
cross("mudstone", m.stone, m.clay_lump)
cross("quartz", m.stone, m.flint)
cross("basalt", m.stone, m.coal_lump)
cross("hematite", m.stone, m.iron_lump)
cross("pumice", m.stone, m.obsidian)
cross("granite_white", m.stone, m.dye_white)

-- Carbonates and evaporites from White Limestone
cross("limestone_blue", tms("limestone_white"), m.dye_blue)
cross("travertine", tms("limestone_white"), m.dye_yellow)
cross("calcite", tms("limestone_white"), m.glass)
cross("marble", tms("limestone_white"), m.coal_lump)
cross("geyserite", tms("limestone_white"), m.dye_white)
cross("calcite_grey", tms("limestone_white"), m.dye_grey)
cross("calcite_orange", tms("limestone_white"), m.dye_orange)
cross("celestine", tms("limestone_white"), m.dye_cyan)
cross("fluorite", tms("limestone_white"), m.dye_violet)
cross("howlite", tms("limestone_white"), m.clay_lump)

-- Andesite and what crystallises in it
cross("diorite", tms("andesite"), m.dye_white)
cross("gabbro", tms("andesite"), m.dye_dark_grey)
cross("pyroxene", tms("andesite"), m.dye_brown)
cross("aegirine", tms("andesite"), m.dye_green)
cross("sodalite", tms("andesite"), m.dye_blue)
cross("eudialite", tms("andesite"), m.dye_magenta)
cross("agate_gray", tms("andesite"), m.flint)

-- Basalt and its relatives
cross("basalt_columnar", tms("basalt"), m.dye_grey)
cross("scoria", tms("basalt"), m.dye_red)
cross("opal", tms("basalt"), m.flint)
cross("serpentine", tms("basalt"), m.dye_green)
cross("moonstone", tms("basalt"), m.dye_cyan)
cross("black_moonstone", tms("basalt"), m.dye_dark_grey)
cross("slate", tms("basalt"), m.clay_lump)

-- Volcanic ash rocks from Pumice
cross("tuff_beige", tms("pumice"), m.dye_white)
cross("tuff_grey", tms("pumice"), m.dye_grey)
cross("tuff_red", tms("pumice"), m.dye_orange)

-- Sediments, fossils and what collects in them, from Mudstone
cross("shale", tms("mudstone"), m.dye_dark_green)
cross("picture_jasper", tms("mudstone"), m.dye_orange)
cross("jasper_red", tms("mudstone"), m.dye_red)
cross("carnotite", tms("mudstone"), m.dye_yellow)
cross("amber", tms("mudstone"), m.dye_brown)
cross("ammolite", tms("mudstone"), m.coal_lump)

-- Pegmatite minerals from Diorite
cross("gneiss", tms("diorite"), m.coal_lump)
cross("lepidolite", tms("diorite"), m.dye_violet)
cross("kyanite", tms("diorite"), m.dye_cyan)
cross("tourmaline_green", tms("diorite"), m.dye_dark_green)
cross("tourmaline_pink", tms("diorite"), m.dye_pink)
cross("tourmaline_paraiba", tms("diorite"), m.dye_blue)
cross("heliodor", tms("diorite"), m.dye_yellow)
cross("amazonite", tms("diorite"), m.dye_green)

-- Ore minerals from Hematite
cross("pyrite", tms("hematite"), m.dye_yellow)
cross("galena", tms("hematite"), m.dye_grey)
cross("covellite", tms("hematite"), m.dye_blue)
cross("crocoite", tms("hematite"), m.dye_orange)
cross("erythrite", tms("hematite"), m.dye_magenta)
cross("vivianite", tms("hematite"), m.dye_dark_green)
cross("chalcanthite", tms("hematite"), m.dye_cyan)
cross("ilvaite", tms("hematite"), m.dye_black)
cross("rhodonite", tms("hematite"), m.dye_pink)

-- Serpentinite rocks
cross("jade", tms("serpentine"), m.dye_green)
cross("soapstone", tms("serpentine"), m.dye_black)
cross("chrysoprase", tms("serpentine"), m.flint)

-- A way into the glow stones that doesn't need mese
cross("glow_calcite", tms("calcite"), m.torch)
