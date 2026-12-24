--!strict
-- Checks for the presentation data and maths: poses, effects, mesh tables. Pure, so it runs in the Studio test place
-- (Presentation.server.luau) and headless (tools/run_checks.luau).
local LIMBS = {}
for _, limb in { "Head", "UpperTorso", "LowerTorso" } do
	LIMBS[limb] = true
end
for _, side in { "Left", "Right" } do
	for _, part in { "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot" } do
		LIMBS[side .. part] = true
	end
end

return function(Modules: any): string
	local S, P = Modules.Config, Modules.PoseMath
	local W, Poses, V = S.Tuning.Weapon, S.Poses, S.Vfx
	local checks = 0
	local function check(ok: any, message: string)
		checks += 1
		assert(ok, message)
	end
	local function close(a: number, b: number, slack: number, message: string)
		check(math.abs(a - b) <= slack, string.format("%s: got %.5f, expected %.5f", message, a, b))
	end

	-- Springs settle on the target, and one long step lands where many short ones do.
	for _, damping in { 0.35, 0.75, 1, 1.5 } do
		local x, v = 0, 3
		for _ = 1, 600 do
			x, v = P.spring(x, v, 1, 3, damping, 1 / 60)
		end
		close(x, 1, 1e-3, "spring settles at damping " .. damping)
		local ax, av = P.spring(0, 3, 1, 3, damping, 0.1)
		local bx, bv = 0, 3
		for _ = 1, 10 do
			bx, bv = P.spring(bx, bv, 1, 3, damping, 0.01)
		end
		close(ax, bx, 1e-6, "spring position does not depend on frame rate")
		close(av, bv, 1e-5, "spring speed does not depend on frame rate")
	end

	-- Every weapon has a swing that passes through the target when the server checks the hit, never jumps, and is back
	-- at rest before the next swing can start.
	for id, weapon in S.Weapons do
		local swing = Poses.swings[id]
		check(swing, id .. " has a swing")
		local startup = weapon.windupSeconds or W.startup[weapon.weight]
		local raised, struck, followed, done = P.keys(swing, startup)
		check(raised < startup and startup < struck, id .. " strikes across the hit check")
		check(raised < struck and struck < followed and followed < done, id .. " keys are in order")
		check(done <= startup + (weapon.reloadSeconds or W.cooldown[weapon.weight]) + 1e-6, id .. " recovers in time")
		check(P.sample(swing, -0.01, startup) == nil and P.sample(swing, done, startup) == nil, id .. " rests outside")
		local last: CFrame? = nil
		for i = 0, math.floor(done * 240) do
			local pose = P.sample(swing, i / 240, startup)
			if pose then
				local cf = pose.hand or pose.mount or CFrame.identity
				if last then
					check((cf.Position - last.Position).Magnitude < 0.25, id .. " moves smoothly")
				end
				last = cf
			end
		end
		for _, name in { "windup", "strike", "follow" } do
			local pose = swing[name]
			check((pose.hand ~= nil) ~= (pose.mount ~= nil), id .. " moves the fist or the mount, not both")
			check((pose.mount ~= nil) == (S.WeaponMeshes[id].at ~= nil), id .. " uses a mount only for two hands")
			for limb in pose.joints do
				check(LIMBS[limb], id .. " names a real limb: " .. limb)
				check(not limb:match("^Right.*Arm$") and limb ~= "RightHand", id .. " leaves the IK arm alone")
				check(not (pose.mount and limb:match("Arm$")), id .. " leaves both IK arms alone")
			end
		end
	end

	-- Stances: every Style has one, on free limbs.
	for id in S.Styles do
		local stance = Poses.stances[id]
		check(stance and stance.bobHz > 0, id .. " has a stance")
		for _, set in { stance.idle, stance.run, stance.bob, stance.roll or {} } do
			for limb in set do
				check(LIMBS[limb] and not limb:match("^Right.*Arm$"), id .. " poses a free limb: " .. limb)
			end
		end
	end
	check(S.Styles.Robot.rollKind == "ThrusterRoll" and Poses.stances.Robot.roll, "Robot dashes on its thrusters")
	check(V.styles.Robot.jets, "Robot has thruster flames")
	-- The dash flies: soles face backward for the thrusters, the free fist leads, and the head still looks ahead.
	local dash = Poses.stances.Robot.roll :: { [string]: CFrame }
	local chest = dash.LowerTorso * dash.UpperTorso
	check((-(chest * dash.LeftUpperArm).UpVector).Z < -0.95, "the dash leads with the fist")
	local fist = chest * P.ahead(chest, CFrame.identity)
	check(fist:FuzzyEq(CFrame.Angles(math.pi / 2, 0, 0), 1e-3), "the dash holds the weapon level, straight ahead")
	check((chest * dash.Head).LookVector.Z < -0.9, "the dash looks where it is going")
	for _, side in { "Left", "Right" } do
		local sole = -(dash.LowerTorso * dash[side .. "UpperLeg"] * dash[side .. "Foot"]).UpVector
		check(sole.Z > 0.95, side .. " sole faces backward in the dash")
	end
	-- The landing crouch keeps the soles flat: hip, knee and ankle cancel out.
	for _, side in { "Left", "Right" } do
		local c = Poses.body.crouch
		local total = c[side .. "UpperLeg"] * c[side .. "LowerLeg"] * c[side .. "Foot"]
		check(total.UpVector.Y > 0.999, side .. " foot stays flat in the crouch")
	end

	-- Two-bone arm on R15 proportions: the grip lands on any target in reach, and points at the ones that are not.
	local upper, lower = Vector3.new(0.5, -0.728, 0), Vector3.new(0, -1.035, 0)
	local function grip(target: Vector3): Vector3
		local shoulder, elbow = P.arm(target, upper, lower)
		return shoulder * (upper + elbow * lower)
	end
	for _, target in
		{
			Vector3.new(0.3, -1.6, 0),
			Vector3.new(0.2, -0.5, -1.6),
			Vector3.new(-0.8, 0.6, -1.2),
			Vector3.new(0.4, 1.5, 0.3),
			Vector3.new(0, -0.313, -1.7),
		}
	do
		close((grip(target) - target).Magnitude, 0, 1e-3, "arm reaches")
	end
	check(grip(Vector3.new(0, 0, -9)).Unit.Z < -0.999, "arm points at a far target")

	-- Ground contact.
	local grounded, jumped, landed = P.contact(true, false, 0, 40, 0)
	check(not grounded and jumped and landed == 0, "jump")
	grounded, jumped = P.contact(true, false, 0, -2, 0)
	check(not grounded and not jumped, "walking off an edge is not a jump")
	grounded, jumped, landed = P.contact(false, true, 0.6, -1, 38)
	check(grounded and landed == 38, "landing reports the fall speed")
	grounded, jumped, landed = P.contact(false, true, 0.05, 0, 38)
	check(grounded and landed == 0, "a tiny hop is not a landing")
	grounded = P.contact(true, true, 0, 30, 0)
	check(not grounded, "leaving the ground while it is still in reach")

	-- Swing arcs hug the true reach: the Bezier's midpoint sits on the circle.
	for id, weapon in S.Weapons do
		local r, a = W.reach[weapon.reach], math.rad(W.arcDegrees[weapon.arc])
		local k = P.arcHandle(r, a)
		local start = CFrame.Angles(0, a / 2, 0) * CFrame.new(0, 0, -r)
		local stop = CFrame.Angles(0, -a / 2, 0) * CFrame.new(0, 0, -r)
		local p1, p2 = start.Position + start.RightVector * k, stop.Position - stop.RightVector * k
		local mid = (start.Position + p1 * 3 + p2 * 3 + stop.Position) / 8
		close(mid.Magnitude, r, r * 0.02, id .. " arc radius")
	end

	-- The round clock: under half the screen's height on every phone, still readable, and never off the side.
	for _, size in
		{ { 667, 317 }, { 812, 317 }, { 932, 372 }, { 390, 786 }, { 1024, 710 }, { 1920, 1022 }, { 3840, 2102 } }
	do
		local w, h = size[1], size[2]
		local l = S.Clock.layout(w, h)
		check(l.height < h * 0.47 and l.height > 140, `the clock is {l.height} px tall on {w} x {h}`)
		check(-l.clockX + 0.23 * l.height < w / 2, `the clock fits on {w} x {h}`)
		check(l.titleX + l.titleWidth < w / 2, `the title fits on {w} x {h}`)
		check(l.clockX + 0.23 * l.height < l.titleX, "the title clears the clock")
		check(l.titleY * l.height - l.titleHeight / 2 - l.icon >= 0, "the icon stays level with the clock")
	end
	for _, name in S.Clock.parts do
		check(S.MeshManifest[name] and S.MeshManifest[name].model == S.Clock.model, name .. " is in the manifest")
	end
	-- Style meshes: a hat and two boots each, all in the manifest, hats inside Roblox's Normal-scale limit.
	for id in S.Styles do
		local hats, boots, backs = 0, 0, 0
		for _, item in S.StyleMeshes[id] do
			local entry = S.MeshManifest[item.mesh]
			check(entry, item.mesh .. " is in the manifest")
			check(LIMBS[item.limb], item.mesh .. " hangs from a real limb")
			if item.fit == "head" then
				hats += 1
				local s = entry.size
				check(s.X <= 1.87 and s.Y <= 2.5 and s.Z <= 1.87, item.mesh .. " fits the hat box")
			elseif item.fit == "foot" then
				boots += 1
			elseif item.limb == "UpperTorso" then
				backs += 1
			end
		end
		check(hats == 1 and boots == 2 and backs == 1, id .. " wears a hat, two boots and something on its back")
	end
	for _, model in
		{
			"Apple",
			"OilBolt",
			"GlueBolt",
			"ShockedBolt",
			"BanquetTable",
			"ArenaDrape",
			"ArenaCandelabra",
			"PortalSconce",
		}
	do
		local found = false
		for _, entry in S.MeshManifest do
			found = found or entry.model == model
		end
		check(found, model .. " is in the manifest")
	end

	-- Effects: complete, inside engine limits, light enough for phones, and never mint (kept for protection).
	local function look(name: string, l: any)
		check(l, name .. " exists")
		check(l.count or l.rate, name .. " emits something")
		check(l.life[1] <= l.life[2] and l.life[2] <= 20, name .. " lifetime")
		check((l.rate or 0) * l.life[2] <= 60 and (l.count or 0) <= 60, name .. " stays light")
		check((l.spread or 0) <= 180, name .. " spread")
		check(l.color ~= S.Theme.mint and l.color2 ~= S.Theme.mint, name .. " is not mint")
	end
	for name, l in V.looks do
		look(name, l)
	end
	for id in S.Weapons do
		check(V.weapons[id], id .. " has weapon effects")
		look(id .. "Hit", V.looks[id .. "Hit"])
		check(V.weapons[id].arc ~= S.Theme.mint, id .. " arc is not mint")
	end
	for id in S.Styles do
		check(V.styles[id], id .. " has style effects")
		look(id .. " roll", V.styles[id].roll)
		if V.styles[id].jets then
			look(id .. " jets", V.styles[id].jets)
		end
	end
	for _, kind in { "Oil", "Glue", "Shocked" } do
		for _, use in { "Trail", "Splash", "Aura" } do
			look(kind .. use, V.looks[kind .. use])
		end
	end
	return string.format("Presentation checks passed: %d", checks)
end
