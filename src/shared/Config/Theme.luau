--!strict
local rgb = Color3.fromRGB
-- Playtest clock colors shared by the sky, arena accents and clock text.
local clock = table.freeze({
	rgb(255, 220, 65),
	rgb(255, 151, 43),
	rgb(255, 88, 12),
	rgb(255, 42, 35),
	rgb(167, 18, 22),
	rgb(220, 20, 60),
	rgb(0, 0, 0),
})
local function sky(color: Color3, decay: Color3, haze: number, density: number)
	return table.freeze({ Color = color, Decay = decay, Haze = haze, Density = density, Glare = 0.2 })
end
return table.freeze({
	ink = rgb(21, 22, 43),
	panel = rgb(39, 40, 68),
	slate = rgb(73, 74, 108),
	cream = rgb(255, 246, 223),
	gold = rgb(255, 195, 76),
	coral = rgb(255, 86, 95),
	mint = rgb(81, 242, 204),
	lilac = rgb(180, 148, 255),
	styles = table.freeze({
		Unicycle = rgb(255, 135, 82),
		Hedgehog = rgb(67, 159, 255),
		Astronaut = rgb(225, 244, 255),
		Wizard = rgb(182, 121, 255),
		Zombie = rgb(156, 235, 99),
		Caveman = rgb(235, 170, 103),
	}),
	clock = clock,
	midnightAura = clock[6],
	-- Title cards: text color per round (Yellow, Orange, Deep Orange, Red, Deep Red, Crimson), then
	-- Midnight (Black text with a Crimson aura) only before a Sloth result.
	titleCards = clock,
	clockFace = table.freeze({ case = rgb(74, 44, 28), face = rgb(255, 246, 223), hands = rgb(21, 22, 43) }),
	-- Placeholder stage palettes; swap freely once the art style is decided.
	stages = table.freeze({
		Arena = table.freeze({ floor = rgb(73, 74, 108), accent = clock[1], tint = rgb(255, 246, 223) }),
		Obby = table.freeze({
			floor = rgb(66, 92, 84),
			accent = rgb(81, 242, 204),
			obstacle = rgb(118, 92, 160),
			tint = rgb(200, 255, 236),
		}),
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
	sky = table.freeze({
		sky(clock[1], rgb(255, 157, 65), 1.4, 0.32),
		sky(clock[2], rgb(239, 92, 44), 1.6, 0.34),
		sky(clock[3], rgb(195, 50, 30), 1.8, 0.36),
		sky(clock[4], rgb(151, 18, 38), 2.6, 0.43),
		sky(clock[5], rgb(91, 9, 24), 2, 0.39),
		sky(clock[6], rgb(71, 5, 28), 1.9, 0.38),
		sky(clock[7], clock[6], 1.7, 0.4),
	}),
})
