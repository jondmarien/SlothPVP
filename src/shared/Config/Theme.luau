--!strict
local rgb = Color3.fromRGB
local function sky(r: number, g: number, b: number, decay: Color3, haze: number, density: number)
	return table.freeze({ Color = rgb(r, g, b), Decay = decay, Haze = haze, Density = density })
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
	sky = table.freeze({
		sky(255, 190, 148, rgb(255, 132, 143), 1.4, 0.32),
		sky(255, 165, 168, rgb(235, 97, 143), 1.6, 0.34),
		sky(223, 150, 202, rgb(134, 80, 185), 1.8, 0.36),
		sky(255, 85, 100, rgb(172, 22, 52), 2.6, 0.43),
		sky(148, 121, 229, rgb(87, 57, 157), 2, 0.39),
		sky(88, 123, 206, rgb(34, 48, 115), 1.9, 0.38),
		sky(52, 68, 128, rgb(15, 17, 46), 1.7, 0.4),
	}),
})
