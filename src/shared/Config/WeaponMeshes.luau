--!strict
-- How each held weapon mesh sits on a fighter. Equipment clones the models in ServerStorage.WeaponMeshes
-- (assets/models/WeaponMeshes/<id>.rbxm, pivot at the imported origin) and places them with these values.
-- Rojo only syncs files into Studio: after a Reimport, export the model back over its .rbxm and commit it.
--
-- Fighters hold weapons in the usual Roblox tool pose: arm raised in front, the weapon in the fist at the hand's
-- grip attachment. In that pose the attachment's axes match the character's: +Y up, -Z forward.
-- `grip` is the point in the model that sits in the fist, and `turn` rotates the model into that frame.
-- A two-hander is welded to the root instead, its grip `at` that offset, and each hand reaches for a grip mesh.
export type Hold = {
	grip: Vector3,
	turn: CFrame,
	at: Vector3?,
	hands: { Right: string, Left: string }?,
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
	Cymbals = { grip = Vector3.new(0, 0, 0.15), turn = forward },
	-- Two-hander at chest height: rear pistol grip in the right fist, forward grip in the left, tank behind.
	Hose = {
		grip = Vector3.new(0, -0.51, 0.53),
		turn = forward,
		at = Vector3.new(0.35, 0.45, -0.8), -- no further out: a standard R15 arm only reaches 2 studs
		hands = { Right = "Hose_Grip", Left = "Hose_ForwardGrip" },
	},
} :: { [string]: Hold })
