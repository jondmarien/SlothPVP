--!strict
-- Hero meshes placed by the stage builders. The server clones the model files in
-- ServerStorage.HeroMeshes (assets/models/HeroMeshes/*.rbxm); it never loads these asset ids at runtime.
-- The ids are the uploaded sources, kept so a later version replaces the same asset (Reimport or a new revision).
-- Rojo only syncs files into Studio: after a new mesh version, export the updated model back over its .rbxm
-- in assets/models/HeroMeshes and commit it, or the next sync puts the old mesh back.
return table.freeze({
	assets = table.freeze({
		IgnorancePortalFrame = "rbxassetid://125237243084599", -- mesh asset (Studio Importer)
		HUBRISPortalFrame = "rbxassetid://113420531038654", -- model asset
		DinnerPlateTrapDoor = "rbxassetid://109021910215897", -- model asset
		ArenaChandelier = "rbxassetid://109354785530825", -- model asset
		ArenaCandle = "rbxassetid://92629292428305", -- model asset
	}),
	-- Dinner plate: the porcelain face is 1.0 stud above the mesh bottom (rim 1.40, gold beads 1.79, measured
	-- in Studio). The face sits this far above the deck: just over the Trap Door disk top (0.01), so they don't z-fight.
	plateFaceHeight = 1.0,
	plateFaceLift = 0.05,
})
