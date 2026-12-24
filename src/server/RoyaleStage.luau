--!strict
-- ROYALE (Wrath / Pride): radius-60 stage whose outer 60% of the diameter crumbles in concentric rings,
-- outside in, down to the radius-24 core by round end. Each ring flashes (telegraph) before it goes.
-- Ring-outs from crumbled rings use a server-side radial check (isOut), never .Touched.
local shared = require(game.ReplicatedStorage.SlothModules).Config
local Types = require(script.Parent.Modes.ModeInterface)
local T, C = shared.Tuning, shared.Theme
local A, R = T.Arena, T.Royale

local Royale = {}
function Royale.build(kit: Types.StageKit, spawn: (number) -> CFrame): Types.StageApi
	local royale = kit.model("ROYALE")
	local palette = C.stages.Royale
	local width = (A.radius - R.endRadius) / R.ringCount
	local rings: { { parts: { Part }, color: Color3, gone: boolean } } = {}
	for ring = 1, R.ringCount do
		local outer = A.radius - (ring - 1) * width
		local color = palette.floor:Lerp(C.ink, if ring % 2 == 0 then 0.18 else 0)
		local parts = {}
		for i = 1, A.segments do
			table.insert(parts, kit.plank(royale, "Ring", i, outer - width, outer, 0, 2, color))
			if ring == 1 then
				local rim = kit.plank(royale, "Rim", i, A.radius - 1, A.radius, 0.12, 0.55, palette.accent, true)
				table.insert(parts, rim)
			end
		end
		table.insert(rings, { parts = parts, color = color, gone = false })
	end
	kit.disk(royale, "Core", R.endRadius + 0.05, 2, A.center - Vector3.yAxis, palette.floor)
	for i = 1, A.segments do
		kit.plank(royale, "Trim", i, R.endRadius - 0.6, R.endRadius, 0.06, 0.3, palette.accent, true)
	end
	local intact, warning = A.radius, false
	local function show(ring: { parts: { Part }, color: Color3, gone: boolean }, visible: boolean)
		ring.gone = not visible
		for _, p in ring.parts do
			p.Transparency = if visible then 0 else 1
			p.CanCollide = visible
			p.CanQuery = visible
			if p.Name == "Ring" then
				p.Color = ring.color
				p.Material = Enum.Material.SmoothPlastic
				p:SetAttribute("Crumbling", nil)
			end
		end
	end
	local function tick(elapsed: number): string
		local crumbled = 0
		warning = false
		for i, ring in rings do
			local at = R.firstCrumbleSeconds + (i - 1) * R.crumbleIntervalSeconds
			if elapsed >= at then
				if not ring.gone then
					show(ring, false)
				end
				crumbled = i
			elseif elapsed >= at - R.telegraphSeconds then
				warning = true
				local flash = math.floor(elapsed * 6) % 2 == 0
				for _, p in ring.parts do
					if p.Name == "Ring" then
						p.Color = if flash then palette.crumble else ring.color
						p.Material = if flash then Enum.Material.Neon else Enum.Material.SmoothPlastic
						-- Marks the warning through the dark half of the blink, with the colour to go back to.
						p:SetAttribute("Crumbling", ring.color)
					end
				end
			end
		end
		intact = A.radius - crumbled * width
		return if warning then "WARNING" else "CLOSED"
	end
	-- Spawn and respawn only on rings that are not about to crumble.
	local function safeRadius(): number
		return intact - (if warning then width else 0) - A.edgeInset
	end
	return {
		id = "Royale",
		model = royale,
		center = A.center,
		radius = A.radius,
		obstacles = false,
		reset = function()
			for _, ring in rings do
				show(ring, true)
			end
			intact, warning = A.radius, false
		end,
		tick = tick,
		setHour = function(index: number)
			local accent = if index > T.Match.rounds then C.midnightAura else C.titleCards[index]
			for _, p in royale:GetChildren() do
				if p:IsA("BasePart") and (p.Name == "Rim" or p.Name == "Trim") then
					p.Color = accent
				end
			end
		end,
		spawn = spawn,
		edge = function(dir: Vector3)
			return kit.pose(dir, safeRadius())
		end,
		respawn = function(from: Vector3)
			return kit.pose(A.center - from, safeRadius())
		end,
		isOut = function(pos: Vector3)
			return Vector3.new(pos.X - A.center.X, 0, pos.Z - A.center.Z).Magnitude > intact
		end,
		safeRadius = safeRadius,
		blocked = function()
			return false
		end,
	}
end
return Royale
