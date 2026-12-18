--!strict
-- NEIGHBOURS // EffectsController
-- ModuleScript inside the "NeighboursClient" LocalScript (StarterPlayerScripts)
-- Client-side visual + audio effects replicated from the server:
-- muzzle flashes, tracers, impacts, hit sparks, damage numbers, hitmarkers, 3D sounds.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Config = require(Shared:WaitForChild("Config"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))

local EffectsController = {}

local player = Players.LocalPlayer
local UIBuilder: any = nil

local function tempPart(props: {[string]: any}, lifetime: number): BasePart
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props) do
		(part :: any)[key] = value
	end
	part.Parent = workspace
	Debris:AddItem(part, lifetime)
	return part
end

local function play3DSound(name: string, position: Vector3)
	local id = (SoundIds :: any)[name]
	if not id then
		return
	end
	local part = tempPart({
		Name = "NeighboursSoundAnchor",
		Size = Vector3.new(0.2, 0.2, 0.2),
		Transparency = 1,
		CFrame = CFrame.new(position),
	}, 3)
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = 0.8
	sound.RollOffMaxDistance = 180
	sound.Parent = part
	sound:Play()
end

local function damageNumber(position: Vector3, amount: number, color: Color3)
	local part = tempPart({
		Name = "DamageNumber",
		Size = Vector3.new(0.2, 0.2, 0.2),
		Transparency = 1,
		CFrame = CFrame.new(position) * CFrame.new(math.random(-40, 40) / 100, 0, math.random(-40, 40) / 100),
	}, 0.9)
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.new(0, 100, 0, 40)
	billboard.AlwaysOnTop = true
	billboard.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Config.Theme.Font
	label.TextSize = 22
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.4
	label.Text = "-" .. math.floor(amount + 0.5)
	label.Parent = billboard

	TweenService:Create(part, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = part.CFrame * CFrame.new(0, 2.2, 0),
	}):Play()
	TweenService:Create(label, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

local function burst(position: Vector3, color: Color3, count: number, speed: number)
	local part = tempPart({
		Name = "BurstAnchor",
		Size = Vector3.new(0.2, 0.2, 0.2),
		Transparency = 1,
		CFrame = CFrame.new(position),
	}, 0.8)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 0.9
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.28),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Lifetime = NumberRange.new(0.2, 0.45)
	emitter.Speed = NumberRange.new(speed * 0.4, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Enabled = false
	emitter.Parent = part
	emitter:Emit(count)
end

local function hitmarker()
	local gui = UIBuilder.getRoot()
	local marker = gui:FindFirstChild("Hitmarker")
	if not marker then
		marker = UIBuilder.create("TextLabel", {
			Name = "Hitmarker",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, -20),
			Size = UDim2.new(0, 80, 0, 30),
			Font = Config.Theme.Font,
			TextSize = 20,
			TextColor3 = Color3.fromRGB(255, 90, 70),
			Text = "✕ HIT",
			Visible = false,
		}, gui)
	end
	marker.TextTransparency = 0
	marker.Visible = true
	TweenService:Create(marker, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
	UIBuilder.playSound("Hitmarker")
end

-- ================================================================ event handling

local function handleEffect(payload: {[any]: any})
	local effectType = payload.Type
	if effectType == "MuzzleFlash" then
		burst(payload.Position :: Vector3, Color3.fromRGB(255, 210, 120), 8, 22)
		local flash = tempPart({
			Name = "MuzzleFlash",
			Size = Vector3.new(0.35, 0.35, 0.35),
			Color = Color3.fromRGB(255, 220, 140),
			Material = Enum.Material.Neon,
			CFrame = CFrame.new(payload.Position :: Vector3),
		}, 0.05)
		local light = Instance.new("PointLight")
		light.Brightness = 6
		light.Range = 12
		light.Color = Color3.fromRGB(255, 210, 130)
		light.Parent = flash

	elseif effectType == "Tracer" then
		local from = payload.From :: Vector3
		local to = payload.To :: Vector3
		local distance = (to - from).Magnitude
		if distance < 0.5 then
			return
		end
		local tracer = tempPart({
			Name = "Tracer",
			Size = Vector3.new(0.08, 0.08, distance),
			Color = Color3.fromRGB(255, 226, 150),
			Material = Enum.Material.Neon,
			Transparency = 0.25,
			CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -distance / 2),
		}, 0.07)
		TweenService:Create(tracer, TweenInfo.new(0.07), { Transparency = 1 }):Play()

	elseif effectType == "Impact" then
		burst(payload.Position :: Vector3, Color3.fromRGB(200, 200, 200), 6, 12)

	elseif effectType == "HitSpark" then
		local position = payload.Position :: Vector3
		burst(position, Color3.fromRGB(255, 90, 60), 14, 18)
		damageNumber(position, payload.Amount :: number, Color3.fromRGB(255, 90, 60))
		UIBuilder.playSound("PunchHit")

	elseif effectType == "BlockSpark" then
		burst(payload.Position :: Vector3, Color3.fromRGB(120, 200, 255), 10, 14)

	elseif effectType == "Hitmarker" then
		if payload.Player == player.Name then
			hitmarker()
		end

	elseif effectType == "Knockdown" then
		UIBuilder.playSound("Knockdown")

	elseif effectType == "Sound" then
		play3DSound(payload.Name :: string, payload.Position :: Vector3)

	elseif effectType == "CashPopup" then
		local part = tempPart({
			Name = "CashPopup",
			Size = Vector3.new(0.2, 0.2, 0.2),
			Transparency = 1,
			CFrame = CFrame.new(payload.Position :: Vector3),
		}, 1.2)
		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.new(0, 120, 0, 40)
		billboard.AlwaysOnTop = true
		billboard.Parent = part
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.Font = Config.Theme.Font
		label.TextSize = 20
		label.TextColor3 = Color3.fromRGB(120, 230, 130)
		label.Text = "+$" .. tostring(payload.Amount)
		label.Parent = billboard
		TweenService:Create(part, TweenInfo.new(1.1), { CFrame = part.CFrame * CFrame.new(0, 2.4, 0) }):Play()
	end
end

-- ================================================================ lifecycle

function EffectsController.start(_controllers: {[string]: any})
	UIBuilder = _controllers["UIBuilder"]
	local effects = Remotes.getEvent("Effects") :: RemoteEvent
	effects.OnClientEvent:Connect(handleEffect)
end

return EffectsController
