--!strict
-- A synced place can also contain an unrelated Folder called Shared.
-- Resolve the M1 module by class before loading anything from it.
export type Body = { root: BasePart, hum: Humanoid, drive: LinearVelocity, face: AlignOrientation }
local storage = game:GetService("ReplicatedStorage")
local function findShared(): ModuleScript
	while true do
		for _, child in storage:GetChildren() do
			if child.Name == "Shared" and child:IsA("ModuleScript") then
				return child
			end
		end
		storage.ChildAdded:Wait()
	end
end
local root = findShared()
return table.freeze({
	Config = require(root),
	Simulation = require(root:WaitForChild("Simulation") :: ModuleScript),
	Motion = require(root:WaitForChild("Motion") :: ModuleScript),
	Sloth = require(root:WaitForChild("Sloth") :: ModuleScript),
	MatchRules = require(root:WaitForChild("MatchRules") :: ModuleScript),
	PoseMath = require(root:WaitForChild("PoseMath") :: ModuleScript),
	MeshFit = require(root:WaitForChild("MeshFit") :: ModuleScript),
})
