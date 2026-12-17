--[[
	VFXController.lua
	Client-side effects renderer. Everything is generated procedurally at
	runtime (no uploaded assets needed): shockwave rings, slash arcs,
	ground craters, beams, hitsparks, afterimages, and the full
	world-ending ultimate cinematic.
]]

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local shared = ReplicatedStorage:WaitForChild("UBShared")
local GameConfig = require(shared.GameConfig)
local Remotes = require(shared.Remotes)

local VFXController = {}

local vfxRemote
local ui, camera

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARKS = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

local player = Players.LocalPlayer

local rng = Random.new()

--------------------------------------------------------------------
-- Primitives
--------------------------------------------------------------------

local function basePart(props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = Color3.new(1, 1, 1)
	for key, value in pairs(props or {}) do
		part[key] = value
	end
	part.Parent = workspace
	return part
end

local function playSound(soundName, position, volume, speed)
	local asset = GameConfig.Sounds[soundName]
	if not asset then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = asset
	sound.Volume = volume or 0.6
	sound.PlaybackSpeed = speed or (0.95 + rng:NextNumber() * 0.1)

	if position then
		local holder = basePart({ Size = Vector3.one, Transparency = 1, CFrame = CFrame.new(position) })
		sound.Parent = holder
		sound:Play()
		Debris:AddItem(holder, 6)
	else
		sound.Parent = game:GetService("SoundService")
		sound:Play()
		Debris:AddItem(sound, 6)
	end
end

local function shockwaveRing(position, startSize, endSize, color, duration, thickness)
	local ring = basePart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(thickness or 0.7, startSize, startSize),
		CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Transparency = 0.15,
	})
	TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = Vector3.new(thickness or 0.7, endSize, endSize),
		Transparency = 1,
		CFrame = CFrame.new(position + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
	}):Play()
	Debris:AddItem(ring, duration + 0.5)
	return ring
end

local function particleBurst(position, texture, count, color, speed, lifetime, size)
	local holder = basePart({ Size = Vector3.one, Transparency = 1, CFrame = CFrame.new(position) })
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 0.9
	emitter.Lifetime = NumberRange.new(lifetime * 0.5, lifetime)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size),
		NumberSequenceKeypoint.new(1, size * 0.2),
	})
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 3
	emitter.Acceleration = Vector3.new(0, -18, 0)
	emitter.Enabled = false
	emitter.Parent = holder
	emitter:Emit(count)
	Debris:AddItem(holder, lifetime + 1)
	return emitter
end

local function flashLight(position, color, brightness, range, duration)
	local holder = basePart({ Size = Vector3.one, Transparency = 1, CFrame = CFrame.new(position) })
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Parent = holder
	TweenService:Create(light, TweenInfo.new(duration, Enum.EasingStyle.Quad), { Brightness = 0 }):Play()
	Debris:AddItem(holder, duration + 0.2)
end

--------------------------------------------------------------------
-- Public effect builders
--------------------------------------------------------------------

function VFXController.SpawnShockwave(position, size, color, heavy)
	shockwaveRing(position, size * 0.15, size, color, heavy and 0.9 or 0.55, heavy and 1.2 or 0.6)
	task.delay(heavy and 0.12 or 0.06, function()
		shockwaveRing(position, size * 0.05, size * 0.65, Color3.new(1, 1, 1), 0.4, 0.35)
	end)
	particleBurst(position + Vector3.new(0, 1, 0), SMOKE, heavy and 26 or 12, color:Lerp(Color3.new(0, 0, 0), 0.4), heavy and 42 or 24, 1.1, heavy and 4 or 2.4)
	particleBurst(position + Vector3.new(0, 1, 0), SPARKS, heavy and 18 or 8, color, heavy and 60 or 36, 0.7, 1.6)
	flashLight(position, color, heavy and 6 or 3, heavy and 48 or 26, heavy and 0.7 or 0.4)

	local distanceToPlayer = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if distanceToPlayer then
		local dist = (distanceToPlayer.Position - position).Magnitude
		if dist < 90 then
			camera.Impulse((heavy and 2.4 or 1.1) * (1 - dist / 90))
		end
	end
	if heavy then
		playSound("Explosion", position, 0.7, 1)
	end
end

function VFXController.SpawnSlash(cf, size, color)
	local blade = basePart({
		Size = Vector3.new(size.X, size.Y, size.Z),
		CFrame = cf,
		Color = color,
		Transparency = 0.1,
	})
	local a0 = Instance.new("Attachment")
	a0.CFrame = CFrame.new(-size.X / 2, 0, 0)
	a0.Parent = blade
	local a1 = Instance.new("Attachment")
	a1.CFrame = CFrame.new(size.X / 2, 0, 0)
	a1.Parent = blade
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.LightEmission = 1
	trail.Lifetime = 0.18
	trail.Parent = blade

	TweenService:Create(blade, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Transparency = 1,
		Size = Vector3.new(size.X * 1.5, 0.05, size.Z * 1.5),
		CFrame = cf * CFrame.Angles(0, 0, math.rad(25)),
	}):Play()
	Debris:AddItem(blade, 0.6)
end

function VFXController.SpawnCrater(position, radius, color)
	local floorY = position.Y - 0.4
	local disc = basePart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, radius * 2, radius * 2),
		CFrame = CFrame.new(position.X, floorY, position.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(20, 10, 10),
		Material = Enum.Material.Slate,
		Transparency = 0,
	})
	TweenService:Create(disc, TweenInfo.new(4, Enum.EasingStyle.Quad), { Transparency = 1 }):Play()
	Debris:AddItem(disc, 4.5)

	for i = 1, 10 do
		local angle = (i / 10) * math.pi * 2 + rng:NextNumber() * 0.5
		local wedge = basePart({
			Size = Vector3.new(radius * 0.55, rng:NextNumber() * 1.6 + 0.6, radius * 0.28),
			CFrame = CFrame.new(position + Vector3.new(math.cos(angle) * radius * 0.55, 0.2, math.sin(angle) * radius * 0.55))
				* CFrame.Angles(0, -angle, math.rad(rng:NextNumber() * 14)),
			Color = Color3.fromRGB(15, 8, 8),
			Material = Enum.Material.Slate,
		})
		TweenService:Create(wedge, TweenInfo.new(3.5), { Transparency = 1 }):Play()
		Debris:AddItem(wedge, 4)
	end

	particleBurst(position + Vector3.new(0, 2, 0), SMOKE, 40, Color3.fromRGB(120, 90, 80), 55, 1.6, 5)
	particleBurst(position + Vector3.new(0, 1, 0), FIRE, 22, color, 35, 1.2, 3.2)
	flashLight(position, color, 8, radius * 3, 0.9)
	playSound("Explosion", position, 0.9, 0.85)
end

function VFXController.SpawnBeam(startPos, endPos, color, radius)
	local length = (endPos - startPos).Magnitude
	local mid = (startPos + endPos) / 2
	local beamCF = CFrame.lookAt(mid, endPos) * CFrame.Angles(0, 0, math.rad(90))

	local core = basePart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(length, radius, radius),
		CFrame = beamCF,
		Color = Color3.new(1, 1, 1),
	})
	local glow = basePart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(length, radius * 2.6, radius * 2.6),
		CFrame = beamCF,
		Color = color,
		Transparency = 0.35,
	})
	flashLight(endPos, color, 10, 40, 0.6)
	particleBurst(endPos, SPARKS, 30, color, 50, 0.8, 2)

	TweenService:Create(core, TweenInfo.new(0.45, Enum.EasingStyle.Quart), { Size = Vector3.new(length, 0.1, 0.1), Transparency = 1 }):Play()
	TweenService:Create(glow, TweenInfo.new(0.45, Enum.EasingStyle.Quart), { Size = Vector3.new(length, 0.3, 0.3), Transparency = 1 }):Play()
	Debris:AddItem(core, 0.8)
	Debris:AddItem(glow, 0.8)
	playSound("Heavy", endPos, 0.8, 0.8)
end

function VFXController.SpawnHitSpark(position, crit)
	particleBurst(position, SPARKS, crit and 20 or 10, GameConfig.Colors.Hit, crit and 40 or 24, 0.5, crit and 1.8 or 1.1)
	flashLight(position, GameConfig.Colors.Hit, crit and 5 or 2.5, crit and 22 or 14, 0.25)
	playSound("Hit", position, 0.5, crit and 0.85 or 1.1)
end

function VFXController.SpawnAfterimage(character, color)
	local ok, clone = pcall(function()
		character.Archivable = true
		return character:Clone()
	end)
	if not ok or not clone then
		return
	end
	for _, obj in ipairs(clone:GetDescendants()) do
		if obj:IsA("BasePart") then
			obj.Color = color or GameConfig.Colors.Secondary
			obj.Material = Enum.Material.Neon
			obj.Transparency = 0.4
			obj.Anchored = true
			obj.CanCollide = false
		elseif not obj:IsA("BasePart") and not obj:IsA("Model") then
			obj:Destroy()
		end
	end
	local humanoid = clone:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:Destroy()
	end
	clone.Parent = workspace
	for _, part in ipairs(clone:GetDescendants()) do
		if part:IsA("BasePart") then
			TweenService:Create(part, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { Transparency = 1 }):Play()
		end
	end
	Debris:AddItem(clone, 0.6)
end

--------------------------------------------------------------------
-- Ultimate cinematics
--------------------------------------------------------------------

local function ultimateCharge(payload)
	local position = payload.Position
	local duration = payload.Duration or 2.4

	playSound("UltimateRoar", position, 1, 1)
	camera.SetBlur(14, duration * 0.6)
	camera.SetBaseFOV(78)

	local holder = basePart({ Size = Vector3.one, Transparency = 1, CFrame = CFrame.new(position) })
	local light = Instance.new("PointLight")
	light.Color = GameConfig.Colors.Ultimate
	light.Brightness = 0
	light.Range = 120
	light.Parent = holder
	TweenService:Create(light, TweenInfo.new(duration, Enum.EasingStyle.Quad), { Brightness = 15 }):Play()
	Debris:AddItem(holder, duration + 1)

	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = FIRE
	emitter.Color = ColorSequence.new(GameConfig.Colors.Ultimate, GameConfig.Colors.Primary)
	emitter.LightEmission = 1
	emitter.Lifetime = NumberRange.new(0.8, 1.6)
	emitter.Speed = NumberRange.new(10, 26)
	emitter.Size = NumberSequence.new(4, 0.5)
	emitter.Rate = 90
	emitter.Parent = holder
	task.delay(duration, function()
		emitter.Enabled = false
	end)

	for t = 0, duration, 0.35 do
		task.delay(t, function()
			shockwaveRing(position, 30 - t * 8, 6, GameConfig.Colors.Primary, 0.5, 0.5)
			camera.Impulse(0.5 + t * 0.9)
		end)
	end
end

local function ultimateBlast(payload)
	local position = payload.Position
	local radius = payload.Radius or 260

	camera.SetBaseFOV(70)
	camera.SetBlur(0, 0.2)
	camera.Impulse(12)
	playSound("Explosion", position, 1, 0.6)
	playSound("Explosion", position, 1, 0.9)

	if ui then
		ui.WhiteFlash()
	end

	local dome = basePart({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 10,
		CFrame = CFrame.new(position),
		Color = Color3.new(1, 1, 1),
		Transparency = 0.05,
	})
	TweenService:Create(dome, TweenInfo.new(1.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = Vector3.one * radius * 1.4,
		Transparency = 1,
	}):Play()
	Debris:AddItem(dome, 2.2)

	for i = 1, 6 do
		task.delay(i * 0.18, function()
			shockwaveRing(position, radius * 0.05, radius * (0.6 + i * 0.12), i % 2 == 0 and Color3.new(1, 1, 1) or GameConfig.Colors.Ultimate, 1.2, 1.5)
		end)
	end

	for i = 1, 10 do
		task.delay(0.2 + i * 0.14, function()
			local angle = rng:NextNumber() * math.pi * 2
			local dist = radius * (0.25 + rng:NextNumber() * 0.7)
			local landing = position + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
			local ground = workspace:Raycast(landing + Vector3.new(0, 120, 0), Vector3.new(0, -300, 0))
			local impact = ground and ground.Position or landing
			VFXController.SpawnShockwave(impact, 45, GameConfig.Colors.Primary, true)
			VFXController.SpawnCrater(impact, 9, GameConfig.Colors.Ultimate)
		end)
	end

	flashLight(position, Color3.new(1, 1, 1), 20, radius, 2)
	camera.SetBlur(0, 3)
end

--------------------------------------------------------------------
-- Remote binding
--------------------------------------------------------------------

local RENDERERS

local function onVFX(kind, payload)
	local renderer = RENDERERS[kind]
	if renderer and payload then
		renderer(payload)
	end
end

local function watchBlockingHighlights(character)
	local highlight = Instance.new("Highlight")
	highlight.FillColor = Color3.fromRGB(90, 160, 255)
	highlight.FillTransparency = 0.75
	highlight.OutlineColor = Color3.fromRGB(140, 200, 255)
	highlight.Enabled = false
	highlight.Parent = character
	local function apply()
		highlight.Enabled = character:GetAttribute("Blocking") == true
	end
	character:GetAttributeChangedSignal("Blocking"):Connect(apply)
	apply()
end

function VFXController.Init(deps)
	ui = deps.UI
	camera = deps.Camera

	RENDERERS = {
		Shockwave = function(p) VFXController.SpawnShockwave(p.Position, p.Size or 20, p.Color or GameConfig.Colors.Shockwave, p.Size and p.Size > 30) end,
		Slash = function(p) VFXController.SpawnSlash(p.CFrame, p.Size or Vector3.new(10, 1, 10), p.Color or GameConfig.Colors.Primary) end,
		Crater = function(p) VFXController.SpawnCrater(p.Position, p.Radius or 12, p.Color or GameConfig.Colors.Ultimate) end,
		Beam = function(p) VFXController.SpawnBeam(p.Start, p.Finish, p.Color or GameConfig.Colors.Beam, p.Radius or 2) end,
		HitSpark = function(p) VFXController.SpawnHitSpark(p.Position, p.Crit) end,
		GuardBreak = function(p)
			if p.Position then
				shockwaveRing(p.Position, 2, 16, Color3.fromRGB(140, 200, 255), 0.5, 0.5)
				particleBurst(p.Position, SPARKS, 26, Color3.fromRGB(160, 220, 255), 50, 0.8, 1.8)
				playSound("Hit", p.Position, 1, 0.7)
			end
		end,
		Death = function(p)
			particleBurst(p.Position, SMOKE, 20, Color3.fromRGB(200, 60, 60), 30, 1.2, 3)
		end,
		UltimateCharge = ultimateCharge,
		UltimateBlast = ultimateBlast,
	}

	vfxRemote = Remotes.Get("VFX")
	vfxRemote.OnClientEvent:Connect(onVFX)

	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other.Character then
			watchBlockingHighlights(other.Character)
		end
		other.CharacterAdded:Connect(watchBlockingHighlights)
	end
end

function VFXController.PlaySound(soundName, position, volume, speed)
	playSound(soundName, position, volume, speed)
end

function VFXController.GetRNG()
	return rng
end

return VFXController
