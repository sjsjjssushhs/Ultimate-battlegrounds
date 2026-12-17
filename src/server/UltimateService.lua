--[[
	UltimateService.lua
	The G-key world ender: "WORLD SHATTER".
	Validates the meter server-side, then executes a multi-phase cinematic:
	charge -> blast -> map destruction -> mass damage/ragdoll/fling.
	Map destruction unanchors real geometry and flings it into the sky.
]]

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local shared = ReplicatedStorage:WaitForChild("UBShared")
local GameConfig = require(shared.GameConfig)
local Remotes = require(shared.Remotes)

local UltimateService = {}

local combatRequest
local combatService

local Ultimate = GameConfig.Ultimate

local function isProtected(part)
	for _, name in ipairs(GameConfig.CharacterBlacklist) do
		if part.Name == name then
			return true
		end
	end
	return false
end

local function darkenWorld(duration)
	local originalBrightness = Lighting.Brightness
	local originalFogEnd = Lighting.FogEnd
	local tweenIn = TweenService:Create(Lighting, TweenInfo.new(duration * 0.4, Enum.EasingStyle.Quad), {
		Brightness = 0.15,
		FogEnd = 400,
		FogColor = Color3.fromRGB(30, 5, 5),
	})
	tweenIn:Play()
	task.delay(duration + 2, function()
		TweenService:Create(Lighting, TweenInfo.new(4, Enum.EasingStyle.Quad), {
			Brightness = originalBrightness,
			FogEnd = originalFogEnd,
		}):Play()
	end)
end

local function destroyMap(epicenter)
	local characters = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = characters
	params.MaxParts = Ultimate.MaxPartsDestroyed

	local parts = workspace:GetPartBoundsInRadius(epicenter, Ultimate.Radius, params)
	local flung = 0

	for _, part in ipairs(parts) do
		if flung >= Ultimate.MaxPartsDestroyed then
			break
		end
		if part.Anchored and part:IsA("BasePart") and not isProtected(part) then
			local size = part.Size
			if math.max(size.X, size.Y, size.Z) <= Ultimate.MaxPartSize then
				part.Anchored = false
				local away = (part.Position - epicenter)
				local horizontal = Vector3.new(away.X, 0, away.Z)
				if horizontal.Magnitude < 1 then
					horizontal = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
				end
				local falloff = 1 - math.clamp(away.Magnitude / Ultimate.Radius, 0, 1)
				part.AssemblyLinearVelocity = horizontal.Unit * Ultimate.FlingPower * (0.4 + falloff)
					+ Vector3.new(0, Ultimate.FlingPower * (0.5 + falloff * 0.8), 0)
				part.AssemblyAngularVelocity = Vector3.new(math.random(-14, 14), math.random(-14, 14), math.random(-14, 14))
				task.delay(math.random(14, 22), function()
					if part.Parent then
						part:Destroy()
					end
				end)
				flung += 1
			end
		end
	end

	return flung
end

local function onUltimateRequest(player)
	if not combatService then
		return
	end

	local data = combatService.GetPlayerData(player)
	if not data or data.UltimateActive or data.Meter < Ultimate.Max then
		return
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) or humanoid.Health <= 0 then
		return
	end
	if character:GetAttribute("Stunned") or character:GetAttribute("Ragdolled") then
		return
	end

	data.UltimateActive = true
	combatService.SetMeter(player, 0)

	local epicenter = root.Position
	combatService.BroadcastVFX("UltimateCharge", { Position = epicenter, Duration = Ultimate.ChargeTime })
	character:SetAttribute("Invulnerable", true)
	darkenWorld(Ultimate.ChargeTime)

	task.wait(Ultimate.ChargeTime)

	if not root.Parent or humanoid.Health <= 0 then
		data.UltimateActive = false
		character:SetAttribute("Invulnerable", false)
		return
	end

	epicenter = root.Position
	combatService.BroadcastVFX("UltimateBlast", { Position = epicenter, Radius = Ultimate.Radius })

	local destroyed = destroyMap(epicenter)

	local playerCharacters = {}
	for _, victim in ipairs(Players:GetPlayers()) do
		if victim.Character then
			playerCharacters[victim.Character] = true
		end
	end

	local function inRadius(model)
		local victimRoot = model:FindFirstChild("HumanoidRootPart")
		if not victimRoot then
			return false
		end
		return (victimRoot.Position - epicenter).Magnitude <= Ultimate.Radius
	end

	for _, victim in ipairs(Players:GetPlayers()) do
		if victim ~= player and victim.Character and inRadius(victim.Character) then
			local victimRoot = victim.Character:FindFirstChild("HumanoidRootPart")
			if victimRoot then
				local away = (victimRoot.Position - epicenter)
				local horizontal = Vector3.new(away.X, 0, away.Z)
				if horizontal.Magnitude < 1 then
					horizontal = Vector3.new(0, 0, 1)
				end
				combatService.DealDamage(player, victim.Character, Ultimate.Damage, {
					Knockback = horizontal.Unit * Ultimate.FlingPower * 0.8 + Vector3.new(0, Ultimate.FlingPower * 0.9, 0),
					Stun = Ultimate.RagdollTime,
					RagdollTime = Ultimate.RagdollTime,
					Crit = true,
				})
			end
		end
	end

	for _, model in ipairs(workspace:GetChildren()) do
		if model:IsA("Model") and not playerCharacters[model] and model ~= character then
			local victimHumanoid = model:FindFirstChildOfClass("Humanoid")
			if victimHumanoid and victimHumanoid.Health > 0 and inRadius(model) then
				local victimRoot = model:FindFirstChild("HumanoidRootPart")
				local away = victimRoot.Position - epicenter
				local horizontal = Vector3.new(away.X, 0, away.Z)
				if horizontal.Magnitude < 1 then
					horizontal = Vector3.new(0, 0, 1)
				end
				combatService.DealDamage(player, model, Ultimate.Damage, {
					Knockback = horizontal.Unit * Ultimate.FlingPower * 0.8 + Vector3.new(0, Ultimate.FlingPower * 0.9, 0),
					Stun = Ultimate.RagdollTime,
					Crit = true,
				})
			end
		end
	end

	character:SetAttribute("Invulnerable", false)

	task.delay(6, function()
		data.UltimateActive = false
	end)
end

function UltimateService.Init(CombatService)
	combatService = CombatService

	combatRequest = Remotes.Get("CombatRequest")

	combatRequest.OnServerEvent:Connect(function(player, request)
		if typeof(request) == "table" and request.Action == "Ultimate" then
			onUltimateRequest(player)
		end
	end)
end

return UltimateService
