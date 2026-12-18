--!strict
-- NEIGHBOURS // HUDController
-- ModuleScript inside the "NeighboursClient" LocalScript (StarterPlayerScripts)
-- The urban HUD: cash, bank, health + armour bars, weapon info with ammo, a speedometer
-- while driving, and routing for server-opened UI and notifications.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))

local HUDController = {}

local player = Players.LocalPlayer
local UIBuilder: any = nil

local cashLabel: TextLabel
local bankLabel: TextLabel
local healthBar: Frame
local healthFill: Frame
local armourBar: Frame
local armourFill: Frame
local weaponLabel: TextLabel
local ammoLabel: TextLabel
local speedFrame: Frame
local speedLabel: TextLabel
local speedUnit: TextLabel

local magCount: number? = nil
local reserveLight = 0
local reserveShell = 0

local function buildHUD()
	local gui = UIBuilder.getRoot()

	-- top-left: money
	local moneyPanel = UIBuilder.panel({
		Name = "MoneyPanel",
		Position = UDim2.new(0, 16, 0, 16),
		Size = UDim2.new(0, 210, 0, 68),
		BackgroundColor3 = Config.Theme.Background,
		BackgroundTransparency = 0.25,
	}, gui)
	UIBuilder.stroke(moneyPanel, Config.Theme.Accent, 1)

	cashLabel = UIBuilder.label({
		Name = "Cash",
		Position = UDim2.new(0, 12, 0, 6),
		Size = UDim2.new(1, -24, 0, 28),
		Font = Config.Theme.Font,
		TextSize = 22,
		TextColor3 = Color3.fromRGB(140, 230, 140),
		Text = "$0",
	}, moneyPanel)
	bankLabel = UIBuilder.label({
		Name = "Bank",
		Position = UDim2.new(0, 12, 0, 36),
		Size = UDim2.new(1, -24, 0, 22),
		TextSize = 16,
		TextColor3 = Config.Theme.AccentAlt,
		Text = "Bank: $0",
	}, moneyPanel)

	-- bottom-left: health + armour
	local vitals = UIBuilder.panel({
		Name = "Vitals",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -16),
		Size = UDim2.new(0, 240, 0, 62),
		BackgroundColor3 = Config.Theme.Background,
		BackgroundTransparency = 0.25,
	}, gui)

	local healthBack = UIBuilder.create("Frame", {
		Name = "HealthBack",
		BackgroundColor3 = Color3.fromRGB(45, 45, 52),
		BorderSizePixel = 0,
		Position = UDim2.new(0, 12, 0, 10),
		Size = UDim2.new(1, -24, 0, 18),
	}, vitals)
	UIBuilder.corner(healthBack, 4)
	healthBar = UIBuilder.create("Frame", {
		Name = "HealthClip",
		BackgroundColor3 = Color3.fromRGB(45, 45, 52),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
	}, healthBack)
	UIBuilder.corner(healthBar, 4)
	healthFill = UIBuilder.create("Frame", {
		Name = "HealthFill",
		BackgroundColor3 = Color3.fromRGB(88, 200, 120),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
	}, healthBar)
	UIBuilder.corner(healthFill, 4)
	UIBuilder.label({
		Name = "HealthText",
		Size = UDim2.new(1, 0, 1, 0),
		Font = Config.Theme.Font,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "100",
		ZIndex = 3,
	}, healthBack)

	local armourBack = UIBuilder.create("Frame", {
		Name = "ArmourBack",
		BackgroundColor3 = Color3.fromRGB(45, 45, 52),
		BorderSizePixel = 0,
		Position = UDim2.new(0, 12, 0, 36),
		Size = UDim2.new(1, -24, 0, 14),
	}, vitals)
	UIBuilder.corner(armourBack, 4)
	armourBar = armourBack
	armourFill = UIBuilder.create("Frame", {
		Name = "ArmourFill",
		BackgroundColor3 = Config.Theme.AccentAlt,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 0, 1, 0),
	}, armourBack)
	UIBuilder.corner(armourFill, 4)

	-- bottom-right: weapon info
	local weaponPanel = UIBuilder.panel({
		Name = "WeaponPanel",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.new(0, 210, 0, 62),
		BackgroundColor3 = Config.Theme.Background,
		BackgroundTransparency = 0.25,
	}, gui)
	weaponLabel = UIBuilder.label({
		Name = "WeaponName",
		Position = UDim2.new(0, 12, 0, 6),
		Size = UDim2.new(1, -24, 0, 24),
		Font = Config.Theme.Font,
		TextSize = 16,
		Text = "FISTS",
	}, weaponPanel)
	ammoLabel = UIBuilder.label({
		Name = "Ammo",
		Position = UDim2.new(0, 12, 0, 32),
		Size = UDim2.new(1, -24, 0, 22),
		TextSize = 18,
		TextColor3 = Config.Theme.TextDim,
		Text = "",
	}, weaponPanel)

	-- bottom-center: speedometer
	speedFrame = UIBuilder.panel({
		Name = "Speedometer",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.new(0, 170, 0, 70),
		BackgroundColor3 = Config.Theme.Background,
		BackgroundTransparency = 0.25,
		Visible = false,
	}, gui)
	speedLabel = UIBuilder.label({
		Name = "Speed",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.new(1, 0, 0, 40),
		Font = Config.Theme.Font,
		TextSize = 34,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Config.Theme.Accent,
		Text = "0",
	}, speedFrame)
	speedUnit = UIBuilder.label({
		Name = "Unit",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -6),
		Size = UDim2.new(1, 0, 0, 16),
		TextSize = 12,
		TextColor3 = Config.Theme.TextDim,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "MPH",
	}, speedFrame)
end

local function updateWeaponDisplay()
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if not tool then
		weaponLabel.Text = "FISTS"
		ammoLabel.Text = ""
		return
	end
	local weaponId = tool:GetAttribute("WeaponId")
	local Shared = game:GetService("ReplicatedStorage"):FindFirstChild("NeighboursShared")
	local WeaponDefinitions = Shared and require(Shared:WaitForChild("WeaponDefinitions"))
	if not weaponId or not WeaponDefinitions then
		weaponLabel.Text = tool.Name
		ammoLabel.Text = ""
		return
	end
	local weapon = WeaponDefinitions.get(weaponId)
	if not weapon then
		return
	end
	weaponLabel.Text = string.upper(weapon.Name)
	if weapon.MagSize then
		local reserve = weapon.Category == "Shotgun" and reserveShell or reserveLight
		ammoLabel.Text = tostring(magCount or weapon.MagSize) .. " / " .. tostring(reserve)
	else
		ammoLabel.Text = "MELEE"
	end
end

local function updateVitals()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local ratio = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
	healthFill.Size = UDim2.new(ratio, 0, 1, 0)
	healthFill.BackgroundColor3 = ratio > 0.5 and Color3.fromRGB(88, 200, 120)
		or (ratio > 0.25 and Color3.fromRGB(240, 180, 60) or Config.Theme.Danger)
	local text = healthFill.Parent.Parent:FindFirstChild("HealthText")
	if text then
		(text :: TextLabel).Text = tostring(math.floor(humanoid.Health + 0.5))
	end
end

-- ================================================================ speedometer

local function updateSpeedometer()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seatPart = humanoid and humanoid.SeatPart
	if seatPart and seatPart:IsA("VehicleSeat") and seatPart.Parent then
		speedFrame.Visible = true
		local velocity = seatPart.AssemblyLinearVelocity
		local flatSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		speedLabel.Text = tostring(math.floor(flatSpeed * 2 + 0.5))
	else
		speedFrame.Visible = false
	end
end

-- ================================================================ lifecycle

function HUDController.start(_controllers: {[string]: any})
	UIBuilder = _controllers["UIBuilder"]
	buildHUD()

	local hudRemote = Remotes.getEvent("HUDState") :: RemoteEvent

	hudRemote.OnClientEvent:Connect(function(kind, a, b)
		if kind == "Profile" and type(a) == "table" then
			cashLabel.Text = Util.formatMoney(a.Cash or 0)
			bankLabel.Text = "Bank: " .. Util.formatMoney(a.Bank or 0)
			if a.Armour and armourFill then
				armourFill.Size = UDim2.new(math.clamp(a.Armour / 100, 0, 1), 0, 1, 0)
			end
			if a.Ammo then
				reserveLight = a.Ammo.Light or 0
				reserveShell = a.Ammo.Shell or 0
			end
			updateWeaponDisplay()
		elseif kind == "Notify" and type(a) == "string" then
			UIBuilder.notify(a, tostring(b))
		elseif kind == "OpenBanking" then
			local Menus = _controllers["Menus"]
			Menus.open("Bank")
		elseif kind == "OpenShop" and type(a) == "string" then
			local Menus = _controllers["Menus"]
			Menus.open("Shop", a)
		elseif kind == "OpenGarage" then
			local Menus = _controllers["Menus"]
			Menus.open("Garage")
		end
	end)

	local inventoryRemote = Remotes.getEvent("Inventory") :: RemoteEvent
	inventoryRemote.OnClientEvent:Connect(function(kind, data)
		if kind == "Sync" and type(data) == "table" then
			magCount = data.Mag
			local Menus = _controllers["Menus"]
			Menus.updateInventory(data)
			updateWeaponDisplay()
		end
	end)

	local interactionRemote = Remotes.getEvent("Interaction") :: RemoteEvent
	interactionRemote.OnClientEvent:Connect(function(kind, a)
		local Menus = _controllers["Menus"]
		if kind == "TradeRequest" and type(a) == "string" then
			Menus.incomingTrade(a)
		elseif kind == "TradeOpened" and type(a) == "string" then
			Menus.openTrade(a)
		elseif kind == "TradeClosed" then
			Menus.closeTrade()
		end
	end)

	RunService.RenderStepped:Connect(function()
		updateVitals()
		updateSpeedometer()
	end)

	player.CharacterAdded:Connect(function()
		task.wait(0.4)
		local inventoryRemote2 = Remotes.getEvent("Inventory")
		inventoryRemote2 and inventoryRemote2:FireServer("RequestSync")
	end)
	task.delay(0.5, function()
		local inventoryRemote2 = Remotes.getEvent("Inventory")
		inventoryRemote2 and inventoryRemote2:FireServer("RequestSync")
	end)
end

return HUDController
