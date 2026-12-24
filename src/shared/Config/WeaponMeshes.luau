--!strict
-- How each held weapon mesh sits on a fighter. Equipment clones the models in ServerStorage.WeaponMeshes
-- (assets/models/WeaponMeshes/<id>.rbxm, pivot at the imported origin) and places them with these values.
-- Rojo only syncs files into Studio: after a Reimport, export the model back over its .rbxm and commit it.
--
-- Fighters hold weapons in the usual Roblox tool pose: arm raised in front, the weapon in the fist at the hand's
-- grip attachment. In that pose the attachment's axes match the character's: +Y up, -Z forward.
-- `grip` is the point in the model that sits in the fist, and `turn` rotates the model into that frame.
-- A two-hander is welded to the root instead, its grip `at` that offset, and each hand reaches for a point in the model.
-- A `pair` puts one part in each fist instead: every fist gets its own copy of the `bar`, with its part `inset` studs
-- inwards of it. `at` is the right fist's place from the root, and the left one mirrors it.
export type Pair = { Right: string, Left: string, bar: string, inset: number, at: CFrame }
export type Hold = {
	grip: Vector3,
	turn: CFrame,
	at: Vector3?,
	hands: { Right: Vector3, Left: Vector3 }?,
	pair: Pair?,
}

local forward = CFrame.Angles(0, math.pi, 0) -- model +Z (the business end) forward

return table.freeze({
	-- Handle in the fist, plumes raised up and forward.
	FeatherDuster = { grip = Vector3.new(0, 0, 0.6), turn = CFrame.Angles(math.rad(55), 0, 0) * forward },
	-- Fingers through the loops, blades forward, scissors upright.
	Scissors = {
		grip = Vector3.new(0, 0, 0.05),
		turn = CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, Vector3.xAxis, -Vector3.zAxis),
	},
	-- Post upright in the fist, the STOP face (the model's -X side) forward.
	StopSign = { grip = Vector3.new(0.11, 1.8, 0), turn = CFrame.Angles(0, -math.pi / 2, 0) },
	BoxFan = { grip = Vector3.new(0, 0, 0.3), turn = forward },
	-- One in each hand, faces turned a little forward, ready to clap.
	Cymbals = {
		grip = Vector3.new(0, 0, 0.15),
		turn = forward,
		pair = {
			Right = "Cymbal_Disk_R",
			Left = "Cymbal_Disk_L",
			bar = "Cymbal_Handle",
			inset = 0.32,
			at = CFrame.new(0.85, 0.2, -1.3) * CFrame.Angles(0, math.rad(-25), 0),
		},
	},
	-- Two-hander, held like a water cannon: a fist on each side of the barrel, tank behind. The two grips under it are in
	-- line, which puts the right forearm through the chest or the front one out of the left arm's reach.
	Hose = {
		grip = Vector3.new(0, 0, 0.5),
		turn = forward,
		at = Vector3.new(0, 0.15, -1.3),
		hands = {
			Right = Vector3.new(-0.44, -0.1, 0.5),
			Left = Vector3.new(0.44, -0.1, 0.5),
		},
	},
} :: { [string]: Hold })
