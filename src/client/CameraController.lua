--[[
	CameraController.lua
	Spring-driven camera effects: impact shake, FOV kicks, and depth blur.
	Everything is impulse-based so effects stack naturally.
]]

local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Spring = require(game:GetService("ReplicatedStorage"):WaitForChild("UBShared"):WaitForChild("Spring"))

local CameraController = {}

local camera = workspace.CurrentCamera
local shakeSpring
local fovSpring
local baseFOV = 70
local blur

local function ensureBlur()
	if blur and blur.Parent then
		return blur
	end
	blur = Lighting:FindFirstChild("UBCombatBlur")
	if not blur then
		blur = Instance.new("BlurEffect")
		blur.Name = "UBCombatBlur"
		blur.Size = 0
		blur.Parent = Lighting
	end
	return blur
end

function CameraController.Init()
	camera = workspace.CurrentCamera
	baseFOV = camera.FieldOfView
	shakeSpring = Spring.new(1.4, 0.55, 0)
	fovSpring = Spring.new(2.2, 0.75, 0)

	RunService:BindToRenderStep("UBCameraFX", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local shake = shakeSpring:Update(dt)
		if shake > 0.001 then
			local t = os.clock() * 34
			local offset = Vector3.new(
				math.noise(t, 0) * shake,
				math.noise(0, t) * shake,
				0
			)
			camera.CFrame = camera.CFrame * CFrame.new(offset * 0.35) * CFrame.Angles(math.rad(offset.Y * 0.8), math.rad(offset.X * 0.8), 0)
		end
		local fovDelta = fovSpring:Update(dt)
		camera.FieldOfView = baseFOV + fovDelta
	end)
end

function CameraController.Impulse(power)
	if shakeSpring then
		shakeSpring:Impulse(power)
	end
end

function CameraController.KickFOV(delta)
	if fovSpring then
		fovSpring:Impulse(delta)
	end
end

function CameraController.SetBlur(size, fadeTime)
	local blurEffect = ensureBlur()
	TweenService:Create(blurEffect, TweenInfo.new(fadeTime or 0.3, Enum.EasingStyle.Quad), { Size = size }):Play()
end

function CameraController.SetBaseFOV(fov)
	baseFOV = fov
end

return CameraController
