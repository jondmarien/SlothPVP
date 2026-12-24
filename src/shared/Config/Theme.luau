--!strict
local rgb = Color3.fromRGB
local hex = Color3.fromHex
local M = Enum.Material
-- PROPOSED 6 PM -> 12 AM ramp (docs/art-direction/01), not separately locked: swap these values freely.
-- Title-card / clock color per hour: 6 PM DUSK, 7 PM, 8 PM, 9 PM DEMON TIME, 10 PM, 11 PM, then 12 AM
-- MIDNIGHT (near-black text with a crimson aura, only before a Sloth result). The ramp keeps darkening
-- through 11 PM; bright crimson is saved for the Midnight aura.
local titleCards = table.freeze({
	hex("FFD447"),
	hex("FF8F2E"),
	hex("E8500F"),
	hex("E11D2A"),
	hex("A8121F"),
	hex("8E0B2E"),
	hex("0B0610"),
})
local midnightAura = hex("DC143C")
-- PROPOSED sky gradient per hour, split from the title-card color: top of the sky, then low sky.
local function gradient(top: string, low: string)
	return table.freeze({ top = hex(top), low = hex(low) })
end
local skyGradient = table.freeze({
	gradient("F6A04A", "FFD447"),
	gradient("E0663A", "FF8F2E"),
	gradient("8E2A3A", "E8500F"),
	gradient("3A0A1E", "E11D2A"),
	gradient("240818", "A8121F"),
	gradient("140612", "6E0A2A"),
	gradient("05030A", "2A0B1E"),
})
-- Atmosphere per hour: Color tints the low sky, Decay tints the sky away from the sun. Haze stays low
-- because the skybox already paints the gradient; high haze floods the whole sky one flat color.
local haze = { 0.7, 0.65, 0.6, 0.5, 0.5, 0.45, 0.4 }
local density = { 0.28, 0.29, 0.3, 0.32, 0.31, 0.3, 0.3 }
local sky = {}
for i, g in skyGradient do
	sky[i] = table.freeze({ Color = g.low, Decay = g.top, Haze = haze[i], Density = density[i], Glare = 0 })
end
-- Per-hour skybox faces drawn from skyGradient by tools/sky.py (assets/sky/). Re-run it and re-upload
-- after changing the gradient. The four side faces share one image.
local function faces(side: string, up: string)
	return table.freeze({ side = "rbxassetid://" .. side, up = "rbxassetid://" .. up })
end
local skybox = table.freeze({
	down = "rbxassetid://136595621318243",
	hours = table.freeze({
		faces("71950520982577", "106498208493438"),
		faces("118789663716755", "72671613215812"),
		faces("100790379976975", "127972199430944"),
		faces("108690298905593", "135457968797542"),
		faces("79582435165959", "86768686183436"),
		faces("76132389661689", "138734451870537"),
		faces("96726390595962", "124246484020213"),
	}),
})
local family = "rbxasset://fonts/families/"
return table.freeze({
	ink = rgb(21, 22, 43),
	panel = rgb(39, 40, 68),
	slate = rgb(73, 74, 108),
	cream = rgb(255, 246, 223),
	gold = rgb(255, 195, 76),
	coral = rgb(255, 86, 95),
	-- Mint is reserved for protective states (respawn shield) and existing HUD cues; not for stages.
	mint = rgb(81, 242, 204),
	lilac = rgb(180, 148, 255),
	-- Locked typography: gothic display for title cards (DUSK, DEMON TIME, MIDNIGHT), serif everywhere
	-- else. Set FontFace explicitly (Gotham was removed and maps to Montserrat).
	fonts = table.freeze({
		display = Font.new(family .. "GrenzeGotisch.json", Enum.FontWeight.Heavy),
		serif = Font.new(family .. "Merriweather.json", Enum.FontWeight.Regular),
		serifBold = Font.new(family .. "Merriweather.json", Enum.FontWeight.Bold),
	}),
	styles = table.freeze({
		Robot = rgb(140, 156, 180),
		Hedgehog = rgb(67, 159, 255),
		Astronaut = rgb(225, 244, 255),
		Wizard = rgb(182, 121, 255),
		Zombie = rgb(156, 235, 99),
		Caveman = rgb(235, 170, 103),
	}),
	-- Robot's accents. The lenses and flame are bright enough to read at every hour; the cyan is bluer than mint, which
	-- stays reserved for protection. tools/build_styles.py paints the meshes with the same colours.
	robot = table.freeze({
		bezel = hex("343945"),
		lens = hex("5CD6FF"),
		flame = hex("FFA63D"),
		core = hex("D9F6FF"),
	}),
	titleCards = titleCards,
	midnightAura = midnightAura,
	skyGradient = skyGradient,
	sky = table.freeze(sky),
	skybox = skybox,
	clockFace = table.freeze({ case = rgb(74, 44, 28), face = rgb(255, 246, 223), hands = rgb(21, 22, 43) }),
	-- Dusk Plaza lobby (locked direction: exactly two portals, IGNORANCE and HUBRIS; visual only).
	lobby = table.freeze({
		plaza = hex("2B2630"),
		plazaMaterial = M.Slate,
		trim = hex("C9A24A"),
		pillar = hex("3A3540"),
		stone = M.Basalt,
		lamp = hex("D9480F"),
		path = hex("4A4450"),
		moon = hex("B3122A"),
		sign = hex("FFF1D0"),
		ignorance = table.freeze({ arch = hex("8C8A92"), vortex = hex("E6DDF5"), material = M.Limestone }),
		hubris = table.freeze({
			arch = hex("6B5320"),
			trim = hex("C9A24A"),
			vortex = hex("DC143C"),
			gate = hex("1A1418"),
			step = hex("241E26"),
			material = M.Marble,
		}),
	}),
	stages = table.freeze({
		-- ARENA (locked direction): elegant banquet hall, no clock elements; the trap door is an ornate plate.
		Arena = table.freeze({
			floor = hex("3B2418"),
			floorAlt = hex("4A2E1E"),
			floorMaterial = M.WoodPlanks,
			inlay = hex("C9A24A"),
			plate = hex("F4EEE2"),
			plateRim = hex("C9A24A"),
			plateWell = hex("E7DECD"),
			column = hex("1E1A22"),
			columnMaterial = M.Marble,
			drape = hex("6E0A1E"),
			cloth = hex("EFE8DA"),
			table = hex("2A1810"),
			hall = hex("120D12"),
			tint = rgb(255, 246, 223),
		}),
		-- OBBY (locked direction): one solid floor; lava only surrounds the stage.
		Obby = table.freeze({
			floor = hex("5B5257"),
			floorMaterial = M.Slate,
			-- Oxblood masonry: dark iron/Metal read as flat black against the dusk sky.
			obstacle = hex("6A2E28"),
			obstacleMaterial = M.Brick,
			-- Decor on each gym piece: gold cap, stone plinth, ember seam (no collision).
			cap = hex("C9A24A"),
			capMaterial = M.Metal,
			plinth = hex("4A3F3E"),
			plinthMaterial = M.Basalt,
			seam = hex("FF6A1F"),
			ramp = hex("6E6469"),
			cliff = hex("3A2D2B"),
			lava = hex("D9400C"),
			tint = rgb(255, 214, 196),
		}),
		-- ROYALE is still open: placeholder palette, unchanged.
		Royale = table.freeze({
			floor = rgb(92, 70, 64),
			accent = rgb(255, 151, 43),
			crumble = rgb(255, 86, 95),
			tint = rgb(255, 214, 196),
		}),
	}),
	-- One color per game on the pick screen (always shown with its label).
	games = table.freeze({
		Greed = rgb(255, 195, 76),
		Gluttony = rgb(255, 151, 43),
		Lust = rgb(255, 120, 190),
		Envy = rgb(156, 235, 99),
		Wrath = rgb(255, 86, 95),
		Pride = rgb(180, 148, 255),
	}),
	-- Status chips and world highlights.
	status = table.freeze({
		Lovestruck = rgb(255, 120, 190),
		Satisfied = rgb(81, 242, 204),
		Enraged = rgb(255, 86, 95),
		Spiteful = rgb(156, 235, 99),
		Oil = rgb(40, 34, 28),
		Glue = rgb(225, 244, 255),
		Shocked = rgb(255, 220, 65),
		Fat = rgb(235, 170, 103),
		NoSprint = rgb(180, 148, 255),
	}),
})
