--!strict
-- What each Movement Style wears, on the player's own avatar. Equipment clones the meshes from
-- ServerStorage.StyleMeshes (assets/models/StyleMeshes/*.rbxm) and welds them on; a Style whose meshes have not
-- been imported yet keeps its simple part props.
--
-- `limb` is the R15 part it hangs from and `at` the attachment in that part (its top centre if there is none).
-- `fit` scales it to the avatar: "head" and "limb" compare the part's width with the 1.2 stud head or `width` the mesh
-- was modelled for, and "foot" also stretches it to the foot's length. Sizes and origins come from MeshManifest.
export type Item = {
	mesh: string,
	limb: string,
	at: string?,
	fit: "head" | "limb" | "foot",
	width: number?,
}

local function hat(mesh: string): Item
	return { mesh = mesh, limb = "Head", at = "HatAttachment", fit = "head" }
end
local function back(mesh: string): Item
	return { mesh = mesh, limb = "UpperTorso", at = "BodyBackAttachment", fit = "limb", width = 2 }
end
local function boots(mesh: string): (Item, Item)
	return { mesh = mesh, limb = "LeftFoot", fit = "foot" }, { mesh = mesh, limb = "RightFoot", fit = "foot" }
end

return table.freeze({
	Robot = { hat("Robot_Hat"), back("Robot_Batteries"), boots("Robot_Boot") },
	Hedgehog = { hat("Hedgehog_Hat"), back("Hedgehog_Quills"), boots("Hedgehog_Boot") },
	Astronaut = { hat("Astronaut_Hat"), back("Astronaut_Pack"), boots("Astronaut_Boot") },
	Wizard = { hat("Wizard_Hat"), back("Wizard_Grimoire"), boots("Wizard_Boot") },
	Zombie = { hat("Zombie_Hat"), back("Zombie_Grave"), boots("Zombie_Boot") },
	Caveman = {
		hat("Caveman_Hat"),
		back("Caveman_Cape"),
		-- No attachment: slim avatars keep theirs outside the arm, and the pads would float.
		{ mesh = "Caveman_Pauldron", limb = "LeftUpperArm", fit = "limb", width = 1 },
		{ mesh = "Caveman_Pauldron", limb = "RightUpperArm", fit = "limb", width = 1 },
		boots("Caveman_Boot"),
	},
} :: { [string]: { Item } })
