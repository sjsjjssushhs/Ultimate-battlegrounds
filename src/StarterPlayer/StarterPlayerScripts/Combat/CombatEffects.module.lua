local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local CombatEffects = {}

local shake = {
	amount = 0,
	duration = 0,
	endTime = 0,
}
local previousOffset = CFrame.identity
local shakeConnection

local function getEffectsGui()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("CombatEffects")
	if existing then
		return existing
	end
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "CombatEffects"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 50
	screenGui.Parent = playerGui
	return screenGui
end

local function spawnPart(position, size, color, shape)
	local part = Instance.new("Part")
	part.Shape = shape or Enum.PartType.Ball
	part.Size = size
	part.CFrame = CFrame.new(position)
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Transparency = 0.15
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = Workspace
	return part
end

local function spawnImpact(position, color, scale)
	scale = scale or 1
	local core = spawnPart(position, Vector3.new(0.8, 0.8, 0.8) * scale, color)
	Debris:AddItem(core, 0.8)
	local tween = TweenService:Create(core, TweenInfo.new(0.28), {
		Size = Vector3.new(2.8, 2.8, 2.8) * scale,
		Transparency = 1,
	})
	tween:Play()

	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = 5
	light.Range = 12 * scale
	light.Parent = core

	local emitter = Instance.new("ParticleEmitter")
	emitter.Lifetime = NumberRange.new(0.18, 0.45)
	emitter.Rate = 0
	emitter.Speed = NumberRange.new(4 * scale, 10 * scale)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.EmissionDirection = Enum.EmissionDirection.Surface
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new(0.09 * scale, 0.02)
	emitter.Transparency = NumberSequence.new(0, 1)
	emitter.Parent = core
	emitter:Emit(24)
end

local function spawnShockwave(position, radius, color)
	local ring = spawnPart(position + Vector3.new(0, 0.15, 0), Vector3.new(1, 0.18, 1), color, Enum.PartType.Cylinder)
	ring.Transparency = 0.35
	Debris:AddItem(ring, 0.65)
	local tween = TweenService:Create(ring, TweenInfo.new(0.48), {
		Size = Vector3.new(radius * 2, 0.08, radius * 2),
		Transparency = 1,
	})
	tween:Play()
end

local function spawnSpeedLines(position, direction)
	for index = 1, 10 do
		local offset = Vector3.new(
			math.sin(index * 12.9898) * 4,
			math.cos(index * 78.233) * 3,
			math.cos(index * 37.719) * 4
		)
		local linePosition = position + offset
		local line = spawnPart(linePosition, Vector3.new(0.05, 0.05, 3), Color3.fromRGB(255, 255, 255))
		line.CFrame = CFrame.lookAt(linePosition, linePosition + direction)
		line.Transparency = 0.25
		Debris:AddItem(line, 0.35)
		local tween = TweenService:Create(line, TweenInfo.new(0.3), { Transparency = 1 })
		tween:Play()
	end
end

local function spawnDash(position, direction)
	for index = 1, 7 do
		local trailPosition = position - direction * (index * 0.55)
			+ Vector3.new(math.sin(index) * 0.35, math.cos(index) * 0.25, math.cos(index) * 0.35)
		local trail = spawnPart(trailPosition, Vector3.new(0.45, 0.45, 1.4), Color3.fromRGB(80, 180, 255))
		trail.CFrame = CFrame.lookAt(trailPosition, trailPosition + direction)
		trail.Transparency = 0.35 + index * 0.06
		Debris:AddItem(trail, 0.5)
		local tween = TweenService:Create(trail, TweenInfo.new(0.35), { Transparency = 1 })
		tween:Play()
	end
	spawnSpeedLines(position, direction)
end

local function ensureShakeConnection()
	if shakeConnection then
		return
	end
	shakeConnection = RunService.RenderStepped:Connect(function()
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		camera.CFrame = camera.CFrame * previousOffset:Inverse()
		previousOffset = CFrame.identity
		local currentTime = os.clock()
		if currentTime < shake.endTime and shake.amount > 0.01 then
			local remaining = (shake.endTime - currentTime) / math.max(shake.duration, 0.001)
			local strength = shake.amount * remaining
			local offset = CFrame.Angles(
				math.rad(math.sin(currentTime * 83) * strength),
				math.rad(math.cos(currentTime * 71) * strength),
				math.rad(math.sin(currentTime * 97) * strength * 0.5)
			)
			previousOffset = offset
			camera.CFrame = camera.CFrame * offset
		end
	end)
end

local function screenShake(amount, duration)
	shake.amount = math.max(shake.amount, amount)
	shake.duration = duration
	shake.endTime = os.clock() + duration
	ensureShakeConnection()
end

local function whiteFlash(duration)
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	flash.BackgroundTransparency = 0
	flash.Parent = getEffectsGui()
	Debris:AddItem(flash, duration + 0.1)
	local tween = TweenService:Create(flash, TweenInfo.new(duration), { BackgroundTransparency = 1 })
	tween:Play()
end

local function isLocalInvolved(data, position)
	local localPlayer = Players.LocalPlayer
	if data.Attacker == localPlayer or data.Target == localPlayer then
		return true
	end
	local camera = Workspace.CurrentCamera
	return camera and (camera.Position - position).Magnitude < 14
end

function CombatEffects.create()
	return {
		Play = function(data)
			if typeof(data) ~= "table" then
				return
			end
			local kind = data.Kind or "Punch"
			local camera = Workspace.CurrentCamera
			local position = typeof(data.Position) == "Vector3" and data.Position or (camera and camera.Position or Vector3.zero)
			local direction = typeof(data.Direction) == "Vector3" and data.Direction or Vector3.new(0, 0, -1)
			local color = Color3.fromRGB(255, 255, 255)
			if kind == "Uppercut" then
				color = Color3.fromRGB(80, 220, 255)
			elseif kind == "GroundSlam" then
				color = Color3.fromRGB(255, 150, 60)
			elseif kind == "Shockwave" then
				color = Color3.fromRGB(180, 100, 255)
			elseif kind == "Finisher" or kind == "ComboFinisher" then
				color = Color3.fromRGB(255, 210, 70)
			elseif kind == "Block" or data.Blocked then
				color = Color3.fromRGB(120, 190, 255)
			end

			if kind == "Dash" then
				spawnDash(position, direction)
			elseif kind == "GroundSlam" then
				spawnShockwave(position, 7, color)
				spawnImpact(position + Vector3.new(0, 0.5, 0), color, 1.5)
				if isLocalInvolved(data, position) then
					screenShake(4, 0.35)
				end
			elseif kind == "Shockwave" then
				spawnShockwave(position, 8, color)
				spawnSpeedLines(position, direction)
				if isLocalInvolved(data, position) then
					screenShake(3, 0.3)
				end
			elseif kind == "ComboFinisher" or kind == "Finisher" then
				spawnImpact(position, color, 2)
				spawnShockwave(position, 5, color)
				spawnSpeedLines(position, direction)
				if isLocalInvolved(data, position) then
					whiteFlash(0.16)
					screenShake(5, 0.4)
				end
			elseif kind == "Uppercut" then
				spawnImpact(position, color, 1.4)
				spawnShockwave(position, 2.5, color)
				if isLocalInvolved(data, position) then
					screenShake(2.5, 0.25)
				end
			elseif data.Blocked or kind == "Block" then
				spawnImpact(position, color, 0.7)
				if isLocalInvolved(data, position) then
					screenShake(0.8, 0.12)
				end
			else
				spawnImpact(position, color, 1)
				if isLocalInvolved(data, position) then
					screenShake(1.2, 0.16)
				end
			end
		end,
	}
end

return CombatEffects
