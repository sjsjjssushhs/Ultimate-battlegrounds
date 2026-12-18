--!strict
-- NEIGHBOURS // SafeZoneService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Safe zones: no fighting inside, slow healing while you stand in one.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Config = require(Shared:WaitForChild("Config"))

local SafeZoneService = {}

local zones: {[BasePart]: number} = {}

function SafeZoneService.registerSafeZone(zonePart: BasePart, radius: number?)
	local radius = radius or 40
	zonePart.CanCollide = false
	zonePart.CanQuery = false
	zonePart.CanTouch = true
	zonePart.Transparency = 1
	zones[zonePart] = radius

	zonePart.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			character:SetAttribute("InSafeZone", true)
		end
	end)

	zonePart.TouchEnded:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and character:GetAttribute("InSafeZone") then
			-- only clear if the player isn't touching another zone
			task.wait(0.2)
			if not SafeZoneService.isInZone(character :: Model) then
				character:SetAttribute("InSafeZone", false)
			end
		end
	end)
end

function SafeZoneService.isInZone(character: Model): boolean
	if not character:GetAttribute("InSafeZone") then
		return false
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	for zone, radius in pairs(zones) do
		if zone.Parent then
			local zoneCenter = zone.Position
			local dx = math.abs(root.Position.X - zoneCenter.X)
			local dy = math.abs(root.Position.Y - zoneCenter.Y)
			local dz = math.abs(root.Position.Z - zoneCenter.Z)
			if dx <= radius and dz <= radius and dy <= 30 then
				return true
			end
		end
	end
	character:SetAttribute("InSafeZone", false)
	return false
end

function SafeZoneService.wire(_dataService: any, _services: {[string]: any})
end

function SafeZoneService.start()
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in ipairs(Players:GetPlayers()) do
				local character = player.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if character and humanoid and humanoid.Health > 0 and humanoid.Health < humanoid.MaxHealth then
					if SafeZoneService.isInZone(character) then
						humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + Config.SafeZones.HealPerSecond)
					end
				end
			end
		end
	end)
end

return SafeZoneService
