--!strict
-- What each Movement Style wears, on the player's own avatar. Equipment clones the meshes from
-- ServerStorage.StyleMeshes (assets/models/StyleMeshes/*.rbxm) and welds them on; a Style whose meshes have not
-- been imported yet keeps its simple part props.
--
-- `limb` is the R15 part it hangs from and `at` the attachment in that part (or an offset when it has none).
-- `fit` scales it to the avatar: "head" and "limb" compare the part's width with the 1.2 stud head or `width` the
-- mesh was modelled for, "foot" also stretches it to the foot's length, "ground" keeps its size and measures from the
-- floor. Sizes and origins come from MeshManifest.
export type Item = {
	mesh: string,
	limb: string,
	at: string?,
	offset: CFrame?,
	fit: "head" | "limb" | "foot" | "ground",
	width: number?,
	spins: boolean?, -- turned by the client as the fighter moves (Poses.wheelRadius)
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
-- The hub sits one wheel radius (0.77) above the floor, slightly behind the feet.
local hub = CFrame.new(0, 0.77, 0.15)

return table.freeze({
	Unicycle = {
		hat("Unicycle_Hat"),
		{ mesh = "Unicycle_Wheel", limb = "HumanoidRootPart", offset = hub, fit = "ground", spins = true },
		{ mesh = "Unicycle_Frame", limb = "HumanoidRootPart", offset = hub, fit = "ground" },
		boots("Unicycle_Boot"),
	},
	Hedgehog = { hat("Hedgehog_Hat"), back("Hedgehog_Quills"), boots("Hedgehog_Boot") },
	Astronaut = { hat("Astronaut_Hat"), back("Astronaut_Pack"), boots("Astronaut_Boot") },
	Wizard = { hat("Wizard_Hat"), boots("Wizard_Boot") },
	Zombie = { hat("Zombie_Hat"), back("Zombie_Grave"), boots("Zombie_Boot") },
	Caveman = {
		hat("Caveman_Hat"),
		{ mesh = "Caveman_Pauldron", limb = "LeftUpperArm", at = "LeftShoulderAttachment", fit = "limb", width = 1 },
		{ mesh = "Caveman_Pauldron", limb = "RightUpperArm", at = "RightShoulderAttachment", fit = "limb", width = 1 },
		boots("Caveman_Boot"),
	},
} :: { [string]: { Item } })
