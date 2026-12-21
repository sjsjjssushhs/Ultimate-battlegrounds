local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local HitDetection = {}

local function flatVector(vector)
	local result = Vector3.new(vector.X, 0, vector.Z)
	if result.Magnitude < 0.001 then
		return Vector3.new(0, 0, -1)
	end
	return result.Unit
end

local function getLookVector(rootPart)
	return flatVector(rootPart.CFrame.LookVector)
end

local function hasLineOfSight(attackerCharacter, targetModel, origin, targetPosition)
	if not attackerCharacter then
		return true
	end
	local parameters = RaycastParams.new()
	parameters.FilterType = Enum.RaycastFilterType.Exclude
	parameters:AddToFilter(attackerCharacter)
	local result = Workspace:Raycast(origin, targetPosition - origin, parameters)
	if not result then
		return true
	end
	return targetModel:IsAncestorOf(result.Instance)
end

local function collectTargets(attackerPlayer, origin, lookVector, range, arc, ignoreLineOfSight)
	local targets = {}
	local seen = {}
	local attackerCharacter = attackerPlayer.Character

	local function addTarget(model, player)
		if not model or not model:IsA("Model") then
			return
		end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local rootPart = model:FindFirstChild("HumanoidRootPart")
		if not humanoid or not rootPart or humanoid.Health <= 0 or seen[humanoid] then
			return
		end
		local displacement = rootPart.Position - origin
		local distance = displacement.Magnitude
		if distance <= 0.001 or distance > range then
			return
		end
		local direction = flatVector(displacement)
		if arc and lookVector:Dot(direction) < arc then
			return
		end
		if not ignoreLineOfSight and not hasLineOfSight(attackerCharacter, model, origin, rootPart.Position) then
			return
		end
		seen[humanoid] = true
		table.insert(targets, {
			Player = player,
			Model = model,
			Humanoid = humanoid,
			RootPart = rootPart,
		})
	end

	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= attackerPlayer and player.Character then
			addTarget(player.Character, player)
		end
	end

	for _, descendant in ipairs(Workspace:GetDescendants()) do
		if descendant:IsA("Model") and (descendant.Name == "TrainingDummy" or descendant:GetAttribute("CombatDummy") == true) then
			addTarget(descendant, nil)
		end
	end

	return targets
end

function HitDetection.getTargets(attackerPlayer, rootPart, range, arc)
	return collectTargets(attackerPlayer, rootPart.Position, getLookVector(rootPart), range, arc)
end

function HitDetection.getTargetsInRadius(attackerPlayer, origin, radius, ignoreLineOfSight)
	return collectTargets(attackerPlayer, origin, Vector3.new(0, 0, -1), radius, nil, ignoreLineOfSight)
end

function HitDetection.getDirection(rootPart, directionName)
	local lookVector = getLookVector(rootPart)
	local rightVector = flatVector(rootPart.CFrame.RightVector)
	if directionName == "Forward" then
		return lookVector
	elseif directionName == "Backward" then
		return -lookVector
	elseif directionName == "Left" then
		return -rightVector
	elseif directionName == "Right" then
		return rightVector
	end
	return nil
end

function HitDetection.isFrontBlocked(targetRoot, attackerRoot)
	local toAttacker = flatVector(attackerRoot.Position - targetRoot.Position)
	return getLookVector(targetRoot):Dot(toAttacker) > 0.1
end

function HitDetection.isAirborne(character, rootPart)
	if not character or not rootPart or not rootPart.Parent then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local state = humanoid:GetState()
		if state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Physics then
			return true
		end
	end
	local parameters = RaycastParams.new()
	parameters.FilterType = Enum.RaycastFilterType.Exclude
	parameters:AddToFilter(character)
	local result = Workspace:Raycast(rootPart.Position + Vector3.new(0, 1, 0), Vector3.new(0, -8, 0), parameters)
	return not result or result.Distance > 5
end

function HitDetection.getGroundPosition(character, rootPart)
	local parameters = RaycastParams.new()
	parameters.FilterType = Enum.RaycastFilterType.Exclude
	if character then
		parameters:AddToFilter(character)
	end
	local result = Workspace:Raycast(rootPart.Position, Vector3.new(0, -30, 0), parameters)
	if result then
		return result.Position
	end
	return rootPart.Position - Vector3.new(0, 3, 0)
end

return HitDetection
