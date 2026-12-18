--!strict
-- NEIGHBOURS // DealershipService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Luxury dealership: rotating display cars on pedestals with buy prompts.
-- The dealership platform itself is built/located by MapService; this module attaches
-- the displays and handles purchases.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))
local VehicleDefinitions = require(Shared:WaitForChild("VehicleDefinitions"))

local DealershipService = {}

local DataServiceModule: any = nil
local VehicleService: any = nil

local displayConnections: {RBXScriptConnection} = {}

function DealershipService.registerDealershipPad(pad: BasePart)
	-- build display pedestals in two rows in front of the pad
	local baseCFrame = pad.CFrame
	local vehicles = VehicleDefinitions.getAll()

	local spacing = 14
	local rowDepth = 12
	local count = #vehicles
	local perRow = math.ceil(count / 2)

	for index, definition in ipairs(vehicles) do
		local row = if index <= perRow then 0 else 1
		local slot = if row == 0 then index - 1 else index - perRow - 1
		local offsetRight = (slot - (perRow - 1) / 2) * spacing
		local offsetForward = -row * rowDepth

		local pedestalCFrame = baseCFrame * CFrame.new(offsetRight, 1.2, offsetForward)

		local pedestal = Util.part({
			Name = "Pedestal_" .. definition.Id,
			Size = Vector3.new(9, 1.2, 9),
			Color = Color3.fromRGB(30, 30, 36),
			Material = Enum.Material.SmoothPlastic,
			CFrame = pedestalCFrame - Vector3.new(0, 1.2, 0) + Vector3.new(0, 0.6, 0),
			Parent = pad.Parent,
		})
		local neon = Util.part({
			Name = "PedestalGlow",
			Size = Vector3.new(9.4, 0.2, 9.4),
			Color = Color3.fromRGB(255, 196, 37),
			Material = Enum.Material.Neon,
			CFrame = pedestalCFrame + Vector3.new(0, 0.65, 0),
			Parent = pad.Parent,
		})

		local displayModel = VehicleService.buildVisualModel(definition, definition.DefaultColor)
		displayModel:PivotTo(baseCFrame * CFrame.new(offsetRight, 2.9, offsetForward) * CFrame.Angles(0, math.rad(180), 0))
		displayModel.Parent = pad.Parent

		-- slow rotation so every angle is visible
		local connection = RunService.Heartbeat:Connect(function()
			if displayModel.Parent and displayModel.PrimaryPart then
				displayModel:PivotTo(displayModel:GetPivot() * CFrame.Angles(0, math.rad(12) * 0.016, 0))
			end
		end)
		table.insert(displayConnections, connection)

		-- buy prompt
		local promptPart = Util.part({
			Name = "BuyTrigger_" .. definition.Id,
			Size = Vector3.new(6, 8, 6),
			Transparency = 1,
			CFrame = pedestalCFrame + Vector3.new(0, 4, 0),
			Parent = pad.Parent,
		})
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Buy " .. Util.formatMoney(definition.Price)
		prompt.ObjectText = definition.Name
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.MaxActivationDistance = 10
		prompt.HoldDuration = 0.4
		prompt.RequiresLineOfSight = false
		prompt.Parent = promptPart
		prompt.Triggered:Connect(function(player)
			DealershipService.tryPurchase(player, definition.Id)
		end)

		local label = Instance.new("BillboardGui")
		label.Size = UDim2.new(0, 200, 0, 60)
		label.StudsOffset = Vector3.new(0, 6, 0)
		label.AlwaysOnTop = false
		label.Parent = promptPart
		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, 0, 0.55, 0)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.TextScaled = true
		nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		nameLabel.Text = definition.Name
		nameLabel.Parent = label
		local priceLabel = Instance.new("TextLabel")
		priceLabel.Size = UDim2.new(1, 0, 0.45, 0)
		priceLabel.Position = UDim2.new(0, 0, 0.55, 0)
		priceLabel.BackgroundTransparency = 1
		priceLabel.Font = Enum.Font.Gotham
		priceLabel.TextScaled = true
		priceLabel.TextColor3 = Color3.fromRGB(255, 196, 37)
		priceLabel.Text = definition.Class .. " · " .. Util.formatMoney(definition.Price)
		priceLabel.Parent = label
	end
end

function DealershipService.tryPurchase(player: Player, vehicleId: string): (boolean, string)
	local definition = VehicleDefinitions.get(vehicleId)
	if not definition then
		return false, "Unknown vehicle"
	end
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return false, "Loading…"
	end
	for _, id in ipairs(profile.OwnedVehicles) do
		if id == vehicleId then
			return false, "You already own the " .. definition.Name
		end
	end
	if profile.Cash < definition.Price then
		return false, "Not enough cash — deposit at the bank"
	end
	if not DataServiceModule.tryRemoveCash(player, definition.Price) then
		return false, "Not enough cash — deposit at the bank"
	end
	table.insert(profile.OwnedVehicles, vehicleId)
	DataServiceModule.markDirty(player)

	local effects = Remotes.getEvent("Effects")
	local root = Util.getRoot(player)
	if effects and root then
		effects:FireAllClients({ Type = "Sound", Name = "Purchase", Position = root.Position })
	end
	local hud = Remotes.getEvent("HUDState")
	if hud then
		hud:FireClient(player, "Notify", "You bought the " .. definition.Name .. "!", "success")
		hud:FireClient(player, "OpenGarage")
	end
	return true, "Purchased " .. definition.Name
end

function DealershipService.wire(dataService: any, services: {[string]: any})
	DataServiceModule = dataService
	VehicleService = services["VehicleService"]
end

function DealershipService.start()
	Players.PlayerRemoving:Connect(function(player)
		-- nothing per-player; displays persist
	end)
end

return DealershipService
