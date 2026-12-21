local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CombatConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local stateRemote = remotes:WaitForChild("CombatState")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local existing = playerGui:FindFirstChild("CombatUI")
if existing then
	existing:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CombatUI"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 10
screenGui.Parent = playerGui

local function clamp(value, minimum, maximum)
	return math.max(minimum, math.min(maximum, value))
end

local function addCorner(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function addStroke(parent, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness or 1
	stroke.Parent = parent
end

local function addGradient(parent, firstColor, secondColor)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(firstColor, secondColor)
	gradient.Rotation = 45
	gradient.Parent = parent
end

local function makeFrame(parent, name, position, size, color, transparency)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = position
	frame.Size = size
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = transparency or 0
	frame.Parent = parent
	addCorner(frame, 8)
	return frame
end

local function makeLabel(parent, name, text, position, size, fontSize, color)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Position = position
	label.Size = size
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.Text = text
	label.TextColor3 = color
	label.TextSize = fontSize
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.Parent = parent
	return label
end

local accentColor = Color3.fromRGB(80, 210, 255)
local textColor = Color3.fromRGB(240, 245, 255)
local mutedColor = Color3.fromRGB(160, 175, 205)

local healthFrame = makeFrame(
	screenGui,
	"Health",
	UDim2.fromOffset(20, 20),
	UDim2.fromOffset(300, 76),
	Color3.fromRGB(15, 18, 32),
	0.08
)
addGradient(healthFrame, Color3.fromRGB(30, 38, 68), Color3.fromRGB(12, 15, 28))
addStroke(healthFrame, accentColor, 1)
makeLabel(healthFrame, "Title", "COMBAT", UDim2.fromOffset(14, 10), UDim2.fromOffset(120, 20), 16, accentColor)
local healthText = makeLabel(
	healthFrame,
	"HealthText",
	"100 / 100",
	UDim2.new(0.4, 0, 0, 10),
	UDim2.new(0.6, -14, 0, 20),
	16,
	textColor
)
healthText.TextXAlignment = Enum.TextXAlignment.Right
local healthBarBackground = makeFrame(
	healthFrame,
	"HealthBarBackground",
	UDim2.fromOffset(14, 44),
	UDim2.new(1, -28, 0, 14),
	Color3.fromRGB(5, 8, 18),
	0
)
local healthBarFill = makeFrame(
	healthBarBackground,
	"HealthBarFill",
	UDim2.fromScale(0, 0),
	UDim2.fromScale(1, 1),
	Color3.fromRGB(80, 230, 150),
	0
)

local statusFrame = makeFrame(
	screenGui,
	"Status",
	UDim2.new(0.5, 0, 0, 20),
	UDim2.fromOffset(420, 44),
	Color3.fromRGB(15, 18, 32),
	0.12
)
statusFrame.AnchorPoint = Vector2.new(0.5, 0)
addGradient(statusFrame, Color3.fromRGB(35, 42, 74), Color3.fromRGB(14, 17, 30))
addStroke(statusFrame, Color3.fromRGB(150, 100, 255), 1)
local statusLabel = makeLabel(
	statusFrame,
	"StatusLabel",
	"Combo 0 | Ready",
	UDim2.fromScale(0, 0),
	UDim2.fromScale(1, 1),
	18,
	textColor
)
statusLabel.TextXAlignment = Enum.TextXAlignment.Center

local abilitiesFrame = Instance.new("Frame")
abilitiesFrame.Name = "Abilities"
abilitiesFrame.AnchorPoint = Vector2.new(0.5, 1)
abilitiesFrame.Position = UDim2.new(0.5, 0, 1, -24)
abilitiesFrame.Size = UDim2.fromOffset(480, 100)
abilitiesFrame.BackgroundTransparency = 1
abilitiesFrame.Parent = screenGui

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = abilitiesFrame

local abilityWidgets = {}
for index, abilityName in ipairs(config.AbilityOrder) do
	local ability = config.Abilities[abilityName]
	local slot = makeFrame(
		abilitiesFrame,
		abilityName,
		UDim2.zero,
		UDim2.fromOffset(108, 88),
		Color3.fromRGB(20, 24, 42),
		0.08
	)
	slot.LayoutOrder = index
	addGradient(slot, Color3.fromRGB(38, 44, 78), Color3.fromRGB(14, 17, 30))
	addStroke(slot, accentColor, 1)
	makeLabel(slot, "Key", ability.Key, UDim2.fromOffset(8, 6), UDim2.fromOffset(24, 22), 16, accentColor)
	makeLabel(slot, "Name", ability.Name, UDim2.fromOffset(8, 54), UDim2.new(1, -16, 0, 22), 14, textColor)
	local cooldownFrame = makeFrame(
		slot,
		"Cooldown",
		UDim2.fromScale(0, 0),
		UDim2.fromScale(1, 1),
		Color3.fromRGB(5, 8, 18),
		0.35
	)
	cooldownFrame.Visible = false
	cooldownFrame.ZIndex = 2
	local cooldownText = makeLabel(
		cooldownFrame,
		"Time",
		"",
		UDim2.fromScale(0, 0),
		UDim2.fromScale(1, 1),
		24,
		textColor
	)
	cooldownText.ZIndex = 3
	cooldownText.TextXAlignment = Enum.TextXAlignment.Center
	abilityWidgets[abilityName] = {
		frame = cooldownFrame,
		text = cooldownText,
	}
end

local controlsLabel = makeLabel(
	screenGui,
	"Controls",
	"M1 Combo | F Block | Q + WASD Dash | 1-4 Abilities",
	UDim2.new(1, -20, 1, -28),
	UDim2.fromOffset(520, 24),
	14,
	mutedColor
)
controlsLabel.AnchorPoint = Vector2.new(1, 1)
controlsLabel.TextXAlignment = Enum.TextXAlignment.Right

local healthHumanoid
local healthConnection

local function updateHealth()
	if not healthHumanoid then
		return
	end
	local health = math.max(0, healthHumanoid.Health)
	local maxHealth = math.max(1, healthHumanoid.MaxHealth)
	local ratio = clamp(health / maxHealth, 0, 1)
	healthBarFill.Size = UDim2.new(ratio, 0, 1, 0)
	healthText.Text = string.format("%d / %d", math.ceil(health), math.ceil(maxHealth))
	if ratio > 0.5 then
		healthBarFill.BackgroundColor3 = Color3.fromRGB(80, 230, 150)
	elseif ratio > 0.25 then
		healthBarFill.BackgroundColor3 = Color3.fromRGB(255, 200, 70)
	else
		healthBarFill.BackgroundColor3 = Color3.fromRGB(255, 80, 100)
	end
end

local function bindCharacter(character)
	local humanoid = character:WaitForChild("Humanoid")
	if healthConnection then
		healthConnection:Disconnect()
	end
	healthHumanoid = humanoid
	healthConnection = humanoid.HealthChanged:Connect(updateHealth)
	humanoid.Died:Connect(updateHealth)
	updateHealth()
end

localPlayer.CharacterAdded:Connect(bindCharacter)
if localPlayer.Character then
	bindCharacter(localPlayer.Character)
end

local cooldownSnapshot = {}
local cooldownReceivedAt = os.clock()

local function updateStatus(state)
	local parts = { "Combo " .. tostring(state.Combo or 0) }
	if state.Blocking then
		table.insert(parts, "Blocking")
	end
	if state.Stunned then
		table.insert(parts, "Stunned")
	end
	if state.Airborne then
		table.insert(parts, "Airborne")
	end
	statusLabel.Text = table.concat(parts, " | ")
end

stateRemote.OnClientEvent:Connect(function(data)
	if typeof(data) == "table" and data.Player == localPlayer and typeof(data.State) == "table" then
		local state = data.State
		cooldownSnapshot = typeof(state.Cooldowns) == "table" and state.Cooldowns or {}
		cooldownReceivedAt = os.clock()
		updateStatus(state)
	end
end)

RunService.Heartbeat:Connect(function()
	local elapsed = os.clock() - cooldownReceivedAt
	for abilityName, widget in pairs(abilityWidgets) do
		local remaining = math.max(0, (cooldownSnapshot[abilityName] or 0) - elapsed)
		widget.frame.Visible = remaining > 0.05
		widget.text.Text = remaining > 0.05 and string.format("%.1f", remaining) or ""
	end
end)
