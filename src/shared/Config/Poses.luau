--!strict
-- Procedural animation data: key poses for the six weapons, Movement Style stances, and body-motion tuning. The client
-- layers these on top of whatever the Animator plays (src/client/PoseController.client.luau); nothing here touches
-- gameplay, and swing timing always comes from Tuning.Weapon.
--
-- Joint offsets are keyed by the limb they move. Angles are degrees in the joint's axes: +X tips a torso or head back
-- and swings an arm or thigh forward, +Y turns left, +Z tips toward the right arm (a left arm raises sideways at -Z).
-- `hand` moves the weapon fist away from its hold in WeaponMeshes: studs in character axes (+Y up, -Z forward), then
-- degrees. IKControl drives the weapon arm, and joint offsets do not work on an IK-driven arm, so never list one here.
-- `mount` moves the Hose, which rides on the root with both fists on it.
local PoseMath = require(script.Parent.Parent.PoseMath)

local function r(x: number, y: number, z: number): CFrame
	return CFrame.fromEulerAngles(math.rad(x), math.rad(y), math.rad(z), Enum.RotationOrder.YXZ)
end
local function at(px: number, py: number, pz: number, x: number?, y: number?, z: number?): CFrame
	return CFrame.new(px, py, pz) * r(x or 0, y or 0, z or 0)
end

local swings: { [string]: PoseMath.Swing } = {
	-- Overhead chop: the sign tips back over the shoulder, then slams down to its full reach.
	StopSign = {
		strikeSeconds = 0.1,
		followSeconds = 0.14,
		recoverSeconds = 0.4,
		windup = {
			hand = at(0.1, 0.85, 0.7, 48, 0, -8),
			joints = {
				UpperTorso = r(9, -16, 0),
				Head = r(-4, 12, 0),
				LeftUpperArm = r(35, 0, -18),
				LeftLowerArm = r(35, 0, 0),
			},
		},
		strike = {
			hand = at(-0.35, -0.3, -0.3, -80, 0, 0),
			joints = {
				UpperTorso = r(-20, 14, 0),
				Head = r(10, -8, 0),
				LeftUpperArm = r(-30, 0, -20),
				LeftLowerArm = r(20, 0, 0),
			},
		},
		follow = {
			hand = at(-0.35, -0.5, -0.2, -88, 4, 0),
			joints = { UpperTorso = r(-24, 16, 0), Head = r(14, -10, 0), LeftUpperArm = r(-35, 0, -24) },
		},
	},
	-- A light, wristy sweep across the face.
	FeatherDuster = {
		strikeSeconds = 0.12,
		followSeconds = 0.12,
		recoverSeconds = 0.28,
		windup = {
			hand = at(0.45, 0.35, 0.4, 10, -52, -14),
			joints = { UpperTorso = r(2, -22, 0), Head = r(0, 16, 4), LeftUpperArm = r(12, 0, -30) },
		},
		strike = {
			hand = at(-0.75, 0.05, -0.2, -34, 38, 10),
			joints = { UpperTorso = r(-7, 20, 0), Head = r(2, -14, -4), LeftUpperArm = r(-18, 0, -34) },
		},
		follow = {
			hand = at(-0.95, 0.2, 0.05, -22, 58, 18),
			joints = { UpperTorso = r(-5, 27, 0), Head = r(2, -18, -6), LeftUpperArm = r(-22, 0, -30) },
		},
	},
	-- A straight stab with a half roll of the wrist, matching the thinnest arc in the game.
	Scissors = {
		strikeSeconds = 0.07,
		followSeconds = 0.08,
		recoverSeconds = 0.2,
		windup = {
			hand = at(0.25, 0.1, 0.8, 4, 0, -30),
			joints = { UpperTorso = r(3, -18, 0), Head = r(0, 14, 0), LeftUpperArm = r(45, 0, -8) },
		},
		strike = {
			hand = at(-0.35, 0, -0.45, -3, 0, 60),
			joints = { UpperTorso = r(-12, 18, 0), Head = r(6, -14, 0), LeftUpperArm = r(-28, 0, -14) },
		},
		follow = {
			hand = at(-0.3, 0, -0.3, -2, 0, 48),
			joints = { UpperTorso = r(-9, 14, 0), Head = r(5, -10, 0), LeftUpperArm = r(-20, 0, -12) },
		},
	},
	-- Arms open, then clap: the free hand slaps in to meet the cymbals.
	Cymbals = {
		strikeSeconds = 0.08,
		followSeconds = 0.16,
		recoverSeconds = 0.22,
		windup = {
			hand = at(0.75, 0.3, 0.45, 8, -38, 0),
			joints = {
				UpperTorso = r(10, 0, 0),
				Head = r(-6, 0, 0),
				LeftUpperArm = r(55, 0, -62),
				LeftLowerArm = r(25, 0, 0),
			},
		},
		strike = {
			hand = at(-0.95, 0.05, 0, 0, 8, 0),
			joints = {
				UpperTorso = r(-12, 0, 0),
				Head = r(8, 0, 0),
				LeftUpperArm = r(82, 0, 24),
				LeftLowerArm = r(14, 0, 0),
			},
		},
		follow = {
			hand = at(-0.7, 0.2, 0.15, 10, 0, 0),
			joints = {
				UpperTorso = r(-4, 0, 0),
				Head = r(3, 0, 0),
				LeftUpperArm = r(74, 0, -8),
				LeftLowerArm = r(18, 0, 0),
			},
		},
	},
	-- Shoves the whole fan forward and leans into the gust.
	BoxFan = {
		strikeSeconds = 0.09,
		followSeconds = 0.2,
		recoverSeconds = 0.3,
		windup = {
			hand = at(-0.2, 0.05, 0.75, 14, -10, 0),
			joints = { UpperTorso = r(11, -8, 0), Head = r(-6, 6, 0), LeftUpperArm = r(50, 0, 14) },
		},
		strike = {
			hand = at(-0.45, 0.1, -0.4, -4, 0, 0),
			joints = { UpperTorso = r(-17, 6, 0), Head = r(10, -4, 0), LeftUpperArm = r(74, 0, 18) },
		},
		follow = {
			hand = at(-0.45, 0.22, -0.25, 7, 0, 0),
			joints = { UpperTorso = r(-13, 4, 0), Head = r(8, -3, 0), LeftUpperArm = r(68, 0, 18) },
		},
	},
	-- One second of building pressure, then a kick that drives the nozzle up and back. Both fists follow the mount.
	Hose = {
		strikeSeconds = 0.06,
		followSeconds = 0.18,
		recoverSeconds = 0.7,
		windup = {
			mount = at(0, -0.16, 0.12, -5, 0, 0),
			joints = { UpperTorso = r(-10, 0, 0), Head = r(6, 0, 0) },
		},
		strike = {
			mount = at(0, 0.1, 0.4, 13, 0, 0),
			joints = { UpperTorso = r(14, 0, 0), Head = r(-8, 0, 0) },
		},
		follow = {
			mount = at(0, 0.05, 0.28, 8, 0, 0),
			joints = { UpperTorso = r(9, 0, 0), Head = r(-5, 0, 0) },
		},
	},
}

export type Stance = {
	idle: { [string]: CFrame },
	run: { [string]: CFrame },
	bobHz: number, -- how fast the stance breathes
	bob: { [string]: CFrame }, -- added and removed on that rhythm
	roll: { [string]: CFrame }?, -- replaces body.tuck while rolling
}

-- How each Style carries itself. Free limbs only: legs stay close to the Animator's walk so feet do not slide.
local stances: { [string]: Stance } = {
	-- Squared up and deliberate, with small clockwork nods. The roll is a flying dash, Astro Boy style: flat out behind
	-- the free fist, legs trailing, soles pointing back so the boot thrusters push the way it is going.
	Robot = {
		idle = { LeftUpperArm = r(8, 0, -8), LeftLowerArm = r(50, 0, 0) },
		run = { UpperTorso = r(-9, 0, 0), Head = r(7, 0, 0), LeftUpperArm = r(-20, 0, -10), LeftLowerArm = r(70, 0, 0) },
		bobHz = 1.1,
		bob = { UpperTorso = r(0, 5, 0), Head = r(0, -9, 0), LeftLowerArm = r(-14, 0, 0) },
		roll = {
			LowerTorso = r(-58, 0, 0),
			UpperTorso = r(-8, 0, 0),
			Head = r(52, 0, 0),
			LeftUpperArm = r(160, 0, 0),
			LeftLowerArm = r(6, 0, 0), -- these three only need naming, so the walk beneath them fades out
			LeftUpperLeg = r(-6, 0, 0),
			RightUpperLeg = r(-6, 0, 0),
			LeftLowerLeg = r(-4, 0, 0),
			RightLowerLeg = r(-4, 0, 0),
			LeftFoot = r(-22, 0, 0),
			RightFoot = r(-22, 0, 0),
		},
	},
	-- Low and leaning in, free arm swept back.
	Hedgehog = {
		idle = { UpperTorso = r(-7, 0, 0), Head = r(6, 0, 0) },
		run = { UpperTorso = r(-16, 0, 0), Head = r(14, 0, 0), LeftUpperArm = r(-48, 0, -12) },
		bobHz = 2.2,
		bob = { UpperTorso = r(-2, 0, 0) },
	},
	-- Slow, weightless drift.
	Astronaut = {
		idle = { LeftUpperArm = r(14, 0, -24), UpperTorso = r(3, 0, 0) },
		run = { LeftUpperArm = r(8, 0, -34), UpperTorso = r(-4, 0, 0) },
		bobHz = 0.45,
		bob = { UpperTorso = r(4, 0, 2), Head = r(-3, 0, 0), LeftUpperArm = r(8, 0, -12) },
	},
	-- Upright and theatrical, free hand raised as if casting.
	Wizard = {
		idle = { UpperTorso = r(4, 8, 0), LeftUpperArm = r(42, 0, -20), LeftLowerArm = r(45, 0, 0) },
		run = { UpperTorso = r(-4, 6, 0), LeftUpperArm = r(30, 0, -28), LeftLowerArm = r(40, 0, 0) },
		bobHz = 0.7,
		bob = { LeftLowerArm = r(12, 0, 0), Head = r(2, 3, 0) },
	},
	-- Arm out, head lolling, one shoulder dropped.
	Zombie = {
		idle = { UpperTorso = r(-6, 0, 6), Head = r(-4, 0, -14), LeftUpperArm = r(68, 0, 6) },
		run = { UpperTorso = r(-10, 0, 8), Head = r(4, 0, -18), LeftUpperArm = r(82, 0, 6) },
		bobHz = 0.8,
		bob = { UpperTorso = r(0, 0, -7), Head = r(0, 8, 6), LeftUpperArm = r(10, 0, 0) },
	},
	-- Hunched, knuckles low.
	Caveman = {
		idle = { UpperTorso = r(-18, 0, 0), Head = r(17, 0, 0), LeftUpperArm = r(22, 0, -20) },
		run = { UpperTorso = r(-26, 0, 0), Head = r(25, 0, 0), LeftUpperArm = r(30, 0, -22) },
		bobHz = 1.3,
		bob = { UpperTorso = r(-3, 0, 3), LeftUpperArm = r(10, 0, 0) },
	},
}

for _, set in { swings, stances } :: { { [string]: any } } do
	for _, entry in set do
		table.freeze(entry)
	end
end

return table.freeze({
	-- Off switch for the joint and hold offsets. Workspace:SetAttribute("PoseLayer", false) does the same live, for
	-- comparing with and without in Studio.
	enabled = true,
	attribute = "PoseLayer",
	swings = table.freeze(swings),
	stances = table.freeze(stances),
	body = table.freeze({
		runSpeed = 24, -- studs/s that counts as a full run
		leanForward = 9, -- degrees at a full run, split between hips and waist
		leanTurn = 11, -- most degrees banked into a turn
		turnRate = 6, -- radians/s of turning for the full bank
		hz = 3.2, -- spring for leans
		damping = 0.75,
		-- In the air: rising stretches the body tall, falling tips it forward and lifts the free arm.
		airborne = { UpperTorso = r(5, 0, 0), Head = r(5, 0, 0), LeftUpperArm = r(0, 0, -45) } :: { [string]: CFrame },
		falling = { UpperTorso = r(-10, 0, 0), Head = r(-8, 0, 0), LeftUpperArm = r(0, 0, -70) } :: { [string]: CFrame },
		-- Landing dips the hips and bends the knees; `landDrop` is studs at the hardest landing.
		landDrop = 0.32,
		landSpeed = 55, -- studs/s of fall for the full dip
		landHz = 3.4,
		landDamping = 0.45,
		crouch = {
			LeftUpperLeg = r(26, 0, 0),
			RightUpperLeg = r(26, 0, 0),
			LeftLowerLeg = r(-50, 0, 0),
			RightLowerLeg = r(-50, 0, 0),
			LeftFoot = r(24, 0, 0),
			RightFoot = r(24, 0, 0),
		} :: { [string]: CFrame },
		-- Rolling tucks the body; the roll itself is still the Style's own movement.
		tuck = {
			UpperTorso = r(-34, 0, 0),
			Head = r(-18, 0, 0),
			LeftUpperArm = r(50, 0, 10),
			LeftLowerArm = r(70, 0, 0),
		} :: { [string]: CFrame },
		-- A hit snaps the torso and head away from the push, then a loose spring settles it.
		flinch = 26, -- degrees at the first swing
		flinchHz = 2.6,
		flinchDamping = 0.35,
		-- Hose windup rattle.
		shake = 0.035, -- studs at full pressure
		shakeHz = 23,
	}),
})
