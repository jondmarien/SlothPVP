--!strict
-- Imported prop meshes (Style wear, mode props, stage dressing). Templates live in ServerStorage.StyleMeshes, ModeMeshes
-- and StageMeshes, synced from assets/models. Sizes and origins come from Config.MeshManifest, so an import with an odd
-- pivot or scale still lands where it was modelled. Everything here returns nil while a mesh has not been imported, and
-- each caller keeps its simple parts as the fallback.
local Storage = game:GetService("ServerStorage")
local Manifest = require(game.ReplicatedStorage.SlothModules).Config.MeshManifest

local Props = {}
export type Set = "StyleMeshes" | "ModeMeshes" | "StageMeshes"

local found: { [string]: MeshPart } = {}
local warned: { [string]: boolean } = {}
-- An import scaled evenly is corrected; one turned or squashed is not the mesh we modelled.
local function matches(actual: Vector3, built: Vector3): boolean
	local ratio = actual / built
	local low, high = math.min(ratio.X, ratio.Y, ratio.Z), math.max(ratio.X, ratio.Y, ratio.Z)
	-- Very thin parts can lose a little to rounding, so compare against the largest side as well.
	local slack = math.max(built.X, built.Y, built.Z) * 0.02 * high
	local off = actual - built * (low + high) / 2
	return high / low < 1.05 or math.max(math.abs(off.X), math.abs(off.Y), math.abs(off.Z)) <= slack
end
local function template(set: Set, name: string): MeshPart?
	if found[name] then
		return found[name]
	end
	local folder = Storage:FindFirstChild(set)
	for _, d in if folder then folder:GetDescendants() else {} do
		if d:IsA("MeshPart") and d.Name == name then
			if matches(d.Size, Manifest[name].size) then
				found[name] = d
				return d
			elseif not warned[name] then
				warned[name] = true
				warn(`{name} is {d.Size} but was built {Manifest[name].size}: check the import rotation. Using parts.`)
			end
		end
	end
	return nil
end

-- A copy of one mesh at its built size: decor only, unanchored and massless, ready to weld. It keeps the template's
-- rotation, which callers must apply: Open Cloud imports face backward, so their .rbxm files store a half turn.
function Props.mesh(set: Set, name: string): MeshPart?
	local source = template(set, name)
	if not source then
		return nil
	end
	local p = source:Clone()
	p.Size = Manifest[name].size
	p.Anchored = false
	p.Massless = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

function Props.weld(base: BasePart, part: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = base
	w.Part1 = part
	w.Parent = part
end

-- A whole model by name, its pivot at the modelled origin. The first part is anchored and carries the rest by welds, so
-- moving the model replicates one CFrame. nil unless every one of its meshes is there.
function Props.model(set: Set, name: string): Model?
	local names = {}
	for mesh, entry in Manifest do
		if entry.model == name then
			table.insert(names, mesh)
		end
	end
	table.sort(names)
	local m = Instance.new("Model")
	m.Name = name
	local base: BasePart? = nil
	for _, mesh in names do
		local p = Props.mesh(set, mesh)
		if not p then
			m:Destroy()
			return nil
		end
		p.CFrame = CFrame.new(Manifest[mesh].center) * p.CFrame.Rotation
		p.Parent = m
		if base then
			Props.weld(base, p)
		else
			base = p
			p.Anchored = true
		end
	end
	if not base then
		m:Destroy()
		return nil
	end
	m.PrimaryPart = base
	base.PivotOffset = base.CFrame:Inverse()
	return m
end

-- Moves a model built here (or any model whose PrimaryPart carries it) by its root part alone. Welds only carry the rest
-- in the workspace, so a model that is not there yet moves whole.
function Props.move(m: Model, cf: CFrame)
	if not m:IsDescendantOf(workspace) then
		m:PivotTo(cf)
		return
	end
	local base = m.PrimaryPart :: BasePart
	base.CFrame = cf * base.PivotOffset:Inverse()
end

return Props
