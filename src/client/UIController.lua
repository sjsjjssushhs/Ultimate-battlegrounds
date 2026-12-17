--[[
	UIController.lua
	Fully programmatic, animated HUD. No manual UI building in Studio needed.
	Design language: dark glass panels, soft strokes, gradient fills,
	spring-driven motion. Includes health bar with damage ghost, ultimate
	meter with ready-pulse, ability bar with cooldown sweeps, combo counter,
	floating damage numbers, hurt vignette and ultimate white flash.
]]

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local shared = ReplicatedStorage:WaitForChild("UBShared")
local GameConfig = require(shared.GameConfig)
local Moves = require(shared.Moves)
local Spring = require(shared.Spring)

local UIController = {}

local player = Players.LocalPlayer

local gui
local screenScale

local healthFill, healthGhost, healthLabel
local healthSpring
local meterFill, meterLabel, meterStroke
local abilitySlots = {}
local comboNumber, comboSuffix
local comboScale
local hurtVignette, whiteFlash
local denyLabel
local comboToken = 0
local meterPulseToken = 0
local comboHolder
local healthSpringLoop

local C = GameConfig.Colors

--------------------------------------------------------------------
-- Builder helpers
--------------------------------------------------------------------

local function corner(instance, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = instance
	return c
end

local function stroke(instance, thickness, transparency, color)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0.5
	s.Color = color or Color3.new(1, 1, 1)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = instance
	return s
end

local function gradient(instance, colorA, colorB, rotation)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(colorA, colorB)
	g.Rotation = rotation or 90
	g.Parent = instance
	return g
end

local function label(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = false
	l.TextSize = 14
	l.TextXAlignment = Enum.TextXAlignment.Center
	for key, value in pairs(props or {}) do
		l[key] = value
	end
	l.Parent = parent
	return l
end

--------------------------------------------------------------------
-- Build
--------------------------------------------------------------------

local function buildHealthBar(parent)
	local holder = Instance.new("Frame")
	holder.Name = "HealthPanel"
	holder.AnchorPoint = Vector2.new(0, 1)
	holder.Position = UDim2.new(0.025, 0, 0.965, 0)
	holder.Size = UDim2.new(0.3, 0, 0, 30)
	holder.BackgroundColor3 = C.UIBackground
	holder.BackgroundTransparency = 0.25
	holder.Parent = parent
	corner(holder, 10)
	stroke(holder, 1.4, 0.75)

	healthGhost = Instance.new("Frame")
	healthGhost.Name = "Ghost"
	healthGhost.AnchorPoint = Vector2.new(0, 0)
	healthGhost.Position = UDim2.new(0, 0, 0, 0)
	healthGhost.Size = UDim2.new(1, 0, 1, 0)
	healthGhost.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	healthGhost.BackgroundTransparency = 0.55
	healthGhost.BorderSizePixel = 0
	healthGhost.Parent = holder
	corner(healthGhost, 10)

	healthFill = Instance.new("Frame")
	healthFill.Name = "Fill"
	healthFill.Size = UDim2.new(1, 0, 1, 0)
	healthFill.BackgroundColor3 = C.Health
	healthFill.BorderSizePixel = 0
	healthFill.Parent = holder
	corner(healthFill, 10)
	gradient(healthFill, Color3.fromRGB(140, 255, 170), Color3.fromRGB(60, 200, 100))

	healthLabel = label(holder, {
		Size = UDim2.new(1, 0, 1, 0),
		Text = "100",
		TextSize = 16,
		Font = Enum.Font.GothamBlack,
	})
	stroke(healthLabel, 1, 0.4, Color3.fromRGB(0, 0, 0))

	healthSpring = Spring.new(3, 0.7, 1)
end

local function buildMeter(parent)
	local holder = Instance.new("Frame")
	holder.Name = "UltimatePanel"
	holder.AnchorPoint = Vector2.new(1, 1)
	holder.Position = UDim2.new(0.975, 0, 0.965, 0)
	holder.Size = UDim2.new(0.3, 0, 0, 30)
	holder.BackgroundColor3 = C.UIBackground
	holder.BackgroundTransparency = 0.25
	holder.Parent = parent
	corner(holder, 10)
	meterStroke = stroke(holder, 1.4, 0.75, C.Ultimate)

	meterFill = Instance.new("Frame")
	meterFill.Name = "Fill"
	meterFill.Size = UDim2.new(0, 0, 1, 0)
	meterFill.BackgroundColor3 = C.Ultimate
	meterFill.BorderSizePixel = 0
	meterFill.Parent = holder
	corner(meterFill, 10)
	gradient(meterFill, Color3.fromRGB(255, 200, 90), Color3.fromRGB(255, 110, 30))

	meterLabel = label(holder, {
		Size = UDim2.new(1, 0, 1, 0),
		Text = "ULTIMATE 0%",
		TextSize = 15,
		Font = Enum.Font.GothamBlack,
	})
	stroke(meterLabel, 1, 0.4, Color3.fromRGB(0, 0, 0))

	denyLabel = label(gui, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(0.975, 0, 0.905, 0),
		Size = UDim2.new(0.3, 0, 0, 18),
		Text = "NOT READY - HIT DUMMIES OR PLAYERS TO CHARGE!",
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		TextColor3 = C.HealthLow,
		Visible = false,
	})
	stroke(denyLabel, 1, 0.5, Color3.fromRGB(0, 0, 0))
end

local function buildAbilityBar(parent)
	local bar = Instance.new("Frame")
	bar.Name = "AbilityBar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 0.97, 0)
	bar.Size = UDim2.new(0, 4 * 72 + 3 * 12, 0, 72)
	bar.BackgroundTransparency = 1
	bar.Parent = parent

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 12)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = bar

	for _, moveId in ipairs(Moves.Order) do
		local move = Moves[moveId]

		local slot = Instance.new("Frame")
		slot.Name = moveId
		slot.Size = UDim2.fromOffset(72, 72)
		slot.BackgroundColor3 = C.UIBackground
		slot.BackgroundTransparency = 0.25
		slot.Parent = bar
		corner(slot, 14)
		stroke(slot, 1.4, 0.7, move.Color)

		local icon = label(slot, {
			Size = UDim2.new(1, 0, 1, -18),
			Position = UDim2.fromOffset(0, 4),
			Text = move.Name:sub(1, 1),
			TextSize = 30,
			Font = Enum.Font.GothamBlack,
			TextColor3 = move.Color,
		})
		stroke(icon, 1, 0.5, Color3.fromRGB(0, 0, 0))

		label(slot, {
			Size = UDim2.new(1, -6, 0, 14),
			Position = UDim2.new(0, 3, 1, -17),
			Text = move.Name:upper(),
			TextSize = 9,
			TextColor3 = Color3.fromRGB(200, 200, 210),
		})

		local keyBadge = Instance.new("Frame")
		keyBadge.Size = UDim2.fromOffset(18, 18)
		keyBadge.AnchorPoint = Vector2.new(1, 0)
		keyBadge.Position = UDim2.new(1, -4, 0, 4)
		keyBadge.BackgroundColor3 = move.Color
		keyBadge.BorderSizePixel = 0
		keyBadge.Parent = slot
		corner(keyBadge, 6)
		local keyNames = {
			[Enum.KeyCode.One] = "1",
			[Enum.KeyCode.Two] = "2",
			[Enum.KeyCode.Three] = "3",
			[Enum.KeyCode.Four] = "4",
		}
		label(keyBadge, {
			Size = UDim2.new(1, 0, 1, 0),
			Text = keyNames[move.Key] or move.Key.Name:sub(1, 1),
			TextSize = 11,
			Font = Enum.Font.GothamBlack,
			TextColor3 = Color3.fromRGB(10, 10, 14),
		})

		local overlay = Instance.new("Frame")
		overlay.Name = "Cooldown"
		overlay.AnchorPoint = Vector2.new(0, 0)
		overlay.Position = UDim2.new(0, 0, 0, 0)
		overlay.Size = UDim2.new(1, 0, 0, 0)
		overlay.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
		overlay.BackgroundTransparency = 0.35
		overlay.BorderSizePixel = 0
		overlay.Visible = false
		overlay.Parent = slot
		corner(overlay, 14)

		local cooldownText = label(slot, {
			Size = UDim2.new(1, 0, 1, 0),
			Text = "",
			TextSize = 22,
			Font = Enum.Font.GothamBlack,
			Visible = false,
		})
		stroke(cooldownText, 1, 0.3, Color3.fromRGB(0, 0, 0))

		abilitySlots[moveId] = { Overlay = overlay, Text = cooldownText, Slot = slot }
	end
end

local function buildComboCounter(parent)
	local holder = Instance.new("Frame")
	holder.Name = "Combo"
	holder.AnchorPoint = Vector2.new(1, 0)
	holder.Position = UDim2.new(0.975, 0, 0.28, 0)
	holder.Size = UDim2.new(0, 220, 0, 90)
	holder.BackgroundTransparency = 1
	holder.Visible = false
	holder.Parent = parent

	comboScale = Instance.new("UIScale")
	comboScale.Parent = holder

	comboNumber = label(holder, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0, 130, 1, 0),
		Text = "0",
		TextSize = 64,
		TextXAlignment = Enum.TextXAlignment.Right,
		Font = Enum.Font.GothamBlack,
		TextColor3 = Color3.new(1, 1, 1),
	})
	comboHolder = holder
	stroke(comboNumber, 2, 0.2, C.Primary)

	comboSuffix = label(holder, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -6),
		Size = UDim2.new(0, 120, 0, 26),
		Text = "HITS",
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Right,
		Font = Enum.Font.GothamBlack,
		TextColor3 = C.Primary,
	})
	stroke(comboSuffix, 1, 0.4, Color3.fromRGB(0, 0, 0))
end

local function buildOverlays(parent)
	hurtVignette = Instance.new("Frame")
	hurtVignette.Name = "HurtVignette"
	hurtVignette.Size = UDim2.fromScale(1, 1)
	hurtVignette.BackgroundColor3 = C.HealthLow
	hurtVignette.BackgroundTransparency = 1
	hurtVignette.BorderSizePixel = 0
	hurtVignette.Parent = parent
	local vignetteGradient = Instance.new("UIGradient")
	vignetteGradient.Rotation = 90
	vignetteGradient.Color = ColorSequence.new(C.HealthLow, C.HealthLow)
	vignetteGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.45, 0.9),
		NumberSequenceKeypoint.new(0.55, 0.9),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	vignetteGradient.Parent = hurtVignette

	whiteFlash = Instance.new("Frame")
	whiteFlash.Name = "WhiteFlash"
	whiteFlash.Size = UDim2.fromScale(1, 1)
	whiteFlash.BackgroundColor3 = Color3.new(1, 1, 1)
	whiteFlash.BackgroundTransparency = 1
	whiteFlash.BorderSizePixel = 0
	whiteFlash.ZIndex = 50
	whiteFlash.Parent = parent

	local title = label(parent, {
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(0.025, 0, 0.03, 0),
		Size = UDim2.new(0, 320, 0, 22),
		Text = "ULTIMATE BATTLEGROUNDS",
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBlack,
		TextColor3 = Color3.fromRGB(230, 230, 240),
		BackgroundTransparency = 1,
	})
	stroke(title, 1, 0.6, Color3.fromRGB(0, 0, 0))
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "UltimateBattlegroundsHUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	screenScale = Instance.new("UIScale")
	screenScale.Parent = gui
	local function updateScale()
		local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
		if viewport then
			screenScale.Scale = math.clamp(viewport.X / 1280, 0.75, 1.4)
		end
	end
	updateScale()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(updateScale)

	buildOverlays(gui)
	buildHealthBar(gui)
	buildMeter(gui)
	buildAbilityBar(gui)
	buildComboCounter(gui)

	gui.Parent = player:WaitForChild("PlayerGui")

	healthSpringLoop()
end

--------------------------------------------------------------------
-- Runtime animation loops
--------------------------------------------------------------------

local RunService = game:GetService("RunService")

local function healthSpringLoopImpl()
	RunService.RenderStepped:Connect(function(dt)
		if healthSpring then
			local value = healthSpring:Update(dt)
			if healthGhost then
				healthGhost.Size = UDim2.new(math.clamp(value, 0, 1), 0, 1, 0)
			end
		end
	end)
end
healthSpringLoop = healthSpringLoopImpl

local function pulseMeter()
	meterPulseToken += 1
	local token = meterPulseToken
	task.spawn(function()
		while token == meterPulseToken do
			TweenService:Create(meterStroke, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				Transparency = 0,
				Thickness = 2.4,
			}):Play()
			TweenService:Create(meterFill, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				BackgroundColor3 = Color3.fromRGB(255, 230, 150),
			}):Play()
			task.wait(0.55)
			TweenService:Create(meterStroke, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				Transparency = 0.15,
				Thickness = 1.6,
			}):Play()
			TweenService:Create(meterFill, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				BackgroundColor3 = C.Ultimate,
			}):Play()
			task.wait(0.55)
		end
	end)
end

--------------------------------------------------------------------
-- Public API
--------------------------------------------------------------------

function UIController.SetHealth(pct)
	pct = math.clamp(pct, 0, 1)
	TweenService:Create(healthFill, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {
		Size = UDim2.new(pct, 0, 1, 0),
		BackgroundColor3 = C.Health:Lerp(C.HealthLow, math.clamp(1 - pct * 2.2, 0, 1)),
	}):Play()
	healthSpring.Target = pct
	healthLabel.Text = tostring(math.ceil(pct * 100))
end

function UIController.SetMeter(value)
	local pct = math.clamp(value / GameConfig.Meter.Max, 0, 1)
	TweenService:Create(meterFill, TweenInfo.new(0.3, Enum.EasingStyle.Quart), {
		Size = UDim2.new(pct, 0, 1, 0),
	}):Play()
	if pct >= 1 then
		meterLabel.Text = "WORLD SHATTER READY  [G]"
		pulseMeter()
	else
		meterLabel.Text = ("ULTIMATE %d%%"):format(math.floor(pct * 100))
		meterPulseToken += 1
		meterStroke.Thickness = 1.4
		meterStroke.Transparency = 0.75
	end
end

function UIController.SetCooldown(moveId, duration)
	local slot = abilitySlots[moveId]
	if not slot then
		return
	end
	local overlay, text = slot.Overlay, slot.Text
	overlay.Visible = true
	text.Visible = true
	slot.Slot.BackgroundTransparency = 0.5

	task.spawn(function()
		local start = os.clock()
		while true do
			local elapsed = os.clock() - start
			local remaining = duration - elapsed
			if remaining <= 0 then
				break
			end
			local frac = remaining / duration
			overlay.Size = UDim2.new(1, 0, frac, 0)
			text.Text = remaining >= 1 and tostring(math.floor(remaining + 0.5)) or ("%.1f"):format(remaining)
			task.wait(0.05)
		end
		overlay.Visible = false
		text.Visible = false
		slot.Slot.BackgroundTransparency = 0.25
		slot.Slot.Size = UDim2.fromOffset(72, 72)
	end)
end

function UIController.ShowCombo(count)
	if count <= 0 then
		return
	end
	comboToken += 1
	local token = comboToken
	comboNumber.Text = tostring(count)
	comboSuffix.Text = count == 1 and "HIT" or "HITS"
	comboNumber.TextColor3 = count >= 10 and C.Ultimate or Color3.new(1, 1, 1)
	comboScale.Scale = 1.4
	comboHolder.Visible = true

	TweenService:Create(comboScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()

	task.delay(2.2, function()
		if token ~= comboToken then
			return
		end
		comboHolder.Visible = false
	end)
end

function UIController.SpawnDamageNumber(position, amount, crit, blocked)
	if typeof(position) ~= "Vector3" then
		return
	end
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.one
	holder.CFrame = CFrame.new(position + Vector3.new((math.random() - 0.5) * 2.5, 2.5, (math.random() - 0.5) * 2.5))
	holder.Parent = workspace

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(120, 50)
	billboard.AlwaysOnTop = true
	billboard.Parent = holder

	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.GothamBlack
	text.Text = blocked and ("BLOCK " .. amount) or tostring(amount)
	text.TextSize = crit and 34 or 24
	text.TextColor3 = blocked and Color3.fromRGB(150, 190, 255) or (crit and C.Crit or C.Hit)
	text.TextStrokeTransparency = 0.2
	text.Parent = billboard

	TweenService:Create(holder, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = holder.CFrame + Vector3.new(0, crit and 4.5 or 3, 0),
	}):Play()
	TweenService:Create(text, TweenInfo.new(0.7, Enum.EasingStyle.Quad), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(holder, 1)
end

function UIController.FlashHurt()
	TweenService:Create(hurtVignette, TweenInfo.new(0.08), { BackgroundTransparency = 0.55 }):Play()
	task.delay(0.1, function()
		TweenService:Create(hurtVignette, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	end)
end

function UIController.WhiteFlash()
	whiteFlash.BackgroundTransparency = 0.05
	TweenService:Create(whiteFlash, TweenInfo.new(1.2, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
end

function UIController.DenyUltimate()
	TweenService:Create(meterFill, TweenInfo.new(0.1), { BackgroundColor3 = C.HealthLow }):Play()
	task.delay(0.12, function()
		TweenService:Create(meterFill, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { BackgroundColor3 = C.Ultimate }):Play()
	end)
	denyLabel.Visible = true
	denyLabel.TextTransparency = 0
	task.delay(1.8, function()
		TweenService:Create(denyLabel, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { TextTransparency = 1 }):Play()
	end)
end

function UIController.Init()
	build()
	UIController.SetMeter(0)
	UIController.SetHealth(1)
end

return UIController
