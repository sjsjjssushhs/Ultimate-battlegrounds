--!strict
-- NEIGHBOURS // Util
-- ModuleScript named "Util" inside ReplicatedStorage > NeighboursShared (Folder)

local Util = {}

function Util.formatMoney(amount: number): string
	local negative = amount < 0
	amount = math.abs(math.floor(amount + 0.5))
	local formatted = tostring(amount)
	while true do
		local replaced
		formatted, replaced = formatted:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if replaced == 0 then break end
	end
	return (negative and "-$" or "$") .. formatted
end

function Util.round(n: number, multiple: number?): number
	multiple = multiple or 1
	return math.floor(n / multiple + 0.5) * multiple
end

function Util.clampMagnitude(v: Vector3, max: number): Vector3
	if v.Magnitude > max then
		return v.Unit * max
	end
	return v
end

function Util.getCharacter(player: Player): Model?
	return player.Character
end

function Util.getHumanoid(player: Player): Humanoid?
	local char = player.Character
	if char then
		return char:FindFirstChildOfClass("Humanoid")
	end
	return nil
end

function Util.getRoot(player: Player): BasePart?
	local char = player.Character
	if char then
		return char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	end
	return nil
end

function Util.distanceBetween(a: Vector3, b: Vector3): number
	return (a - b).Magnitude
end

-- Returns true if a raycast between the two points is not blocked by map geometry
function Util.hasLineOfSight(from: Vector3, to: Vector3, ignoreList: {Instance}): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignoreList
	local direction = to - from
	local result = workspace:Raycast(from, direction, params)
	return result == nil
end

function Util.makeIgnoredForRay(player: Player): {Instance}
	local list: {Instance} = {}
	local char = player.Character
	if char then table.insert(list, char) end
	return list
end

-- Create a basic part quickly (server-side building helper)
local function base(props: {[string]: any}, className: string): Instance
	local inst = Instance.new(className)
	for key, value in pairs(props) do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	if props.Parent then inst.Parent = props.Parent end
	return inst
end

function Util.part(props: {[string]: any}): Part
	local p = base(props, "Part") :: Part
	p.Anchored = p.Anchored == nil and true or p.Anchored
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

function Util.wedge(props: {[string]: any}): WedgePart
	local p = base(props, "WedgePart") :: WedgePart
	p.Anchored = p.Anchored == nil and true or p.Anchored
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

function Util.mesh(props: {[string]: any}, className: string): Instance
	return base(props, className)
end

function Util.sound(props: {[string]: any}): Sound
	return base(props, "Sound") :: Sound
end

function Util.fireAllClientsInRadius(position: Vector3, radius: number, remote: RemoteEvent, ...: any)
	for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
		local root = Util.getRoot(player)
		if root and (root.Position - position).Magnitude <= radius then
			remote:FireClient(player, ...)
		end
	end
end

function Util.deepCopy(tbl: {[any]: any}): {[any]: any}
	local copy: {[any]: any} = {}
	for k, v in pairs(tbl) do
		if type(v) == "table" then
			copy[k] = Util.deepCopy(v)
		else
			copy[k] = v
		end
	end
	return copy
end

return Util
