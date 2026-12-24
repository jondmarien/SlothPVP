--!strict
-- The grandfather clock that opens each round (src/client/Clock.luau), and how big it is on screen. The meshes come from
-- tools/build_clock.py: their origin is the centre of the dial, and MeshManifest places them round it.
export type Layout = {
	height: number,
	clockX: number,
	titleX: number,
	titleY: number, -- as a share of the clock's height, from its top
	titleWidth: number,
	titleHeight: number,
	icon: number, -- the mode icon's side; it stands on the title
}

local Clock = {
	model = "GrandfatherClock",
	parts = table.freeze({ "Clock_Case", "Clock_Dial", "Clock_HourHand", "Clock_MinuteHand", "Clock_Pendulum" }),
	pivot = Vector3.new(0, -1.38, -0.2), -- what the pendulum hangs from
	swing = 9, -- degrees each way; more would touch the window frame
	middle = Vector3.new(0, -0.95, 0), -- centre of the whole clock, for framing
	height = 7.3,
	distance = 3, -- studs in front of the camera, near enough that nothing gets between them
	turn = table.freeze({ 34, 12 }), -- degrees it is turned away at the start and once settled
	-- Its share of the screen's height, and a ceiling in pixels for large monitors.
	share = 0.46,
	tallest = 380,
}

-- Where the clock, and the icon and title beside it, go, in pixels from the middle of a screen this size. The pair is 1.3 times as
-- wide as the clock is tall, and always fits with a margin, upright phones included.
function Clock.layout(width: number, height: number): Layout
	local tall = math.min(height * Clock.share, width * 0.9 / 1.3, Clock.tallest)
	return {
		height = tall,
		clockX = -0.425 * tall,
		titleX = -0.17 * tall,
		titleY = 0.66,
		titleWidth = 0.82 * tall,
		titleHeight = 0.27 * tall,
		icon = 0.42 * tall,
	}
end

return table.freeze(Clock)
