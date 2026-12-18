--!strict
-- NEIGHBOURS // Menus
-- ModuleScript inside the "NeighboursClient" LocalScript (StarterPlayerScripts)
-- One dark urban window with tabs: Inventory · Garage · Bank · Wardrobe · Shop · Players · Settings.
-- Also handles the incoming trade request prompt and the live trade window.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))
local WeaponDefinitions = require(Shared:WaitForChild("WeaponDefinitions"))
local ItemDefinitions = require(Shared:WaitForChild("ItemDefinitions"))
local ClothingDefinitions = require(Shared:WaitForChild("ClothingDefinitions"))
local VehicleDefinitions = require(Shared:WaitForChild("VehicleDefinitions"))

local Menus = {}

local player = Players.LocalPlayer
local UIBuilder: any = nil

local interactionRemote: RemoteEvent
local vehicleRemote: RemoteEvent
local inventoryRemote: RemoteEvent
local economyQuery: RemoteFunction
local shopQuery: RemoteFunction
local characterRemote: RemoteEvent

local window: Frame
local tabButtons: {[string]: TextButton} = {}
local pages: {[string]: Frame} = {}
local currentPage: string? = nil
local currentShopKey = "GunShop"

local inventoryData: {Items: {{Id: string, Count: number}}, Ammo: any, Equipped: string?, Mag: number?} =
	{ Items = {}, Ammo = { Light = 0, Shell = 0 }, Equipped = nil, Mag = nil }

local ownedVehicles: {string} = {}
local vehicleColors: {[string]: {number}} = {}

local tradeFrame: Frame? = nil
local tradePartner: string? = nil
local tradeMySelection: {[string]: boolean} = {}
local tradeMyCashBox: TextBox? = nil
local tradeTheirSummary: TextLabel? = nil

-- ================================================================ window scaffold

local refreshBankPage: () -> ()
local refreshWardrobePage: () -> ()
local refreshShopPage: () -> ()
local refreshPlayersPage: () -> ()
local refreshGaragePage: () -> ()

local function setPage(name: string, arg: any?)
	for tabName, button in pairs(tabButtons) do
		button.BackgroundColor3 = tabName == name and Config.Theme.PanelLight or Config.Theme.Panel
		button.TextColor3 = tabName == name and Config.Theme.Accent or Config.Theme.TextDim
	end
	for pageName, page in pairs(pages) do
		page.Visible = pageName == name
	end
	currentPage = name

	if name == "Bank" then
		refreshBankPage()
	elseif name == "Wardrobe" then
		refreshWardrobePage()
	elseif name == "Shop" then
		refreshShopPage()
	elseif name == "Players" then
		refreshPlayersPage()
	elseif name == "Garage" then
		refreshGaragePage()
	end
end

function Menus.toggle()
	if not window then
		return
	end
	window.Visible = not window.Visible
	UIBuilder.playSound("MenuOpen")
end

function Menus.open(tab: string, arg: any?)
	if not window then
		return
	end
	if arg then
		currentShopKey = arg
	end
	setPage(tab)
	window.Visible = true
	UIBuilder.playSound("MenuOpen")
end

-- ================================================================ row helper

local function makeRow(parent: Frame, height: number): Frame
	local row = UIBuilder.panel({
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = Config.Theme.PanelLight,
		BackgroundTransparency = 0.3,
	}, parent)
	return row
end

-- ================================================================ pages

local function buildInventoryPage(page: Frame)
	local list = UIBuilder.scrollingFrame({
		Size = UDim2.new(1, 0, 1, 0),
	}, page)

	local ammoRow = makeRow(list :: Frame, 44)
	UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 4),
		Size = UDim2.new(1, -20, 0, 18),
		Font = Config.Theme.Font,
		TextSize = 13,
		TextColor3 = Config.Theme.TextDim,
		Text = "AMMO RESERVE",
	}, ammoRow)
	local ammoText = UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 22),
		Size = UDim2.new(1, -20, 0, 18),
		Font = Config.Theme.Font,
		TextSize = 15,
		Text = "Light: 0 · Shells: 0",
	}, ammoRow)
	ammoText.Name = "AmmoText"

	local refresh = UIBuilder.button({
		Size = UDim2.new(1, 0, 0, 36),
		Text = "REFRESH",
		BackgroundColor3 = Config.Theme.Panel,
		TextColor3 = Config.Theme.TextDim,
	}, list :: Frame)
	refresh.MouseButton1Click:Connect(function()
		inventoryRemote:FireServer("RequestSync")
	end)

	local itemsAnchor = UIBuilder.create("Frame", {
		Name = "ItemsAnchor",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 100,
	}, list :: Frame)
	UIBuilder.create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, itemsAnchor)
	itemsAnchor:SetAttribute("IsItemsAnchor", true)
end

local function refreshInventoryPage()
	local page = pages["Inventory"]
	if not page then
		return
	end
	local list = page:FindFirstChildOfClass("ScrollingFrame")
	if not list then
		return
	end
	local ammoRow = list:FindFirstChildOfClass("Frame")
	if ammoRow then
		local ammoText = ammoRow:FindFirstChild("AmmoText")
		if ammoText and ammoText:IsA("TextLabel") then
			ammoText.Text = "Light: " .. tostring(inventoryData.Ammo.Light or 0) .. " · Shells: " .. tostring(inventoryData.Ammo.Shell or 0)
		end
	end
	local anchor = nil
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") and child:GetAttribute("IsItemsAnchor") then
			anchor = child
		end
	end
	if not anchor then
		return
	end
	for _, child in ipairs(anchor:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	for _, entry in ipairs(inventoryData.Items) do
		local item = ItemDefinitions.get(entry.Id)
		local weapon = WeaponDefinitions.get(entry.Id)
		local name = item and item.Name or (weapon and weapon.Name or entry.Id)
		local icon = item and item.Icon or "🔫"
		local description = item and item.Description or (weapon and weapon.Description or "")

		local row = makeRow(anchor, 56)
		UIBuilder.label({
			Position = UDim2.new(0, 10, 0, 6),
			Size = UDim2.new(0.5, 0, 0, 22),
			Font = Config.Theme.Font,
			TextSize = 15,
			Text = icon .. "  " .. name .. (entry.Count > 1 and ("  x" .. entry.Count) or ""),
		}, row)
		UIBuilder.label({
			Position = UDim2.new(0, 10, 0, 30),
			Size = UDim2.new(0.62, -20, 0, 20),
			TextSize = 12,
			TextColor3 = Config.Theme.TextDim,
			Text = description,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, row)

		local equipped = inventoryData.Equipped == entry.Id
		local actionButton = UIBuilder.button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0, 110, 0, 36),
			Text = equipped and "UNEQUIP" or (weapon and "EQUIP" or "USE"),
			BackgroundColor3 = equipped and Config.Theme.Danger or Config.Theme.Accent,
			TextColor3 = equipped and Color3.new(1, 1, 1) or Color3.fromRGB(20, 20, 20),
		}, row)
		actionButton.MouseButton1Click:Connect(function()
			UIBuilder.playSound("MenuClick")
			if equipped then
				inventoryRemote:FireServer("Unequip", entry.Id)
			elseif weapon then
				inventoryRemote:FireServer("Equip", entry.Id)
			else
				inventoryRemote:FireServer("Use", entry.Id)
			end
		end)
	end
end

local function buildGaragePage(page: Frame)
	local list = UIBuilder.scrollingFrame({ Size = UDim2.new(1, 0, 1, 0) }, page)
	list.Name = "GarageList"

	local colorsRow = makeRow(list :: Frame, 80)
	colorsRow.Name = "ColorsRow"
	UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 4),
		Size = UDim2.new(1, -20, 0, 18),
		Font = Config.Theme.Font,
		TextSize = 13,
		TextColor3 = Config.Theme.TextDim,
		Text = "RESPRAY YOUR SPAWNED VEHICLE",
	}, colorsRow)
	local swatchHolder = UIBuilder.create("Frame", {
		Name = "Swatches",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0, 26),
		Size = UDim2.new(1, -20, 0, 44),
	}, colorsRow)
	UIBuilder.create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
	}, swatchHolder)
	local palette = {
		Color3.fromRGB(196, 40, 40), Color3.fromRGB(240, 127, 18), Color3.fromRGB(255, 196, 37),
		Color3.fromRGB(88, 200, 120), Color3.fromRGB(45, 105, 198), Color3.fromRGB(120, 90, 200),
		Color3.fromRGB(240, 240, 245), Color3.fromRGB(25, 25, 28), Color3.fromRGB(150, 150, 160),
	}
	for _, color in ipairs(palette) do
		local swatch = UIBuilder.create("TextButton", {
			Size = UDim2.new(0, 36, 0, 36),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Text = "",
		}, swatchHolder)
		UIBuilder.corner(swatch, 6)
		swatch.MouseButton1Click:Connect(function()
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local seat = humanoid and humanoid.SeatPart
			local model = seat and seat:FindFirstAncestorOfClass("Model")
			if model and model:GetAttribute("IsVehicle") and model:GetAttribute("OwnerUserId") == player.UserId then
				vehicleRemote:FireServer("Paint", model, color)
			else
				UIBuilder.notify("Sit in your vehicle to respray it", "info")
			end
		end)
	end
end

refreshGaragePage = function()
	local page = pages["Garage"]
	if not page then
		return
	end
	local list = page:FindFirstChild("GarageList")
	if not list then
		return
	end
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") and child.Name ~= "ColorsRow" then
			child:Destroy()
		end
	end

	local garageHint = makeRow(list :: Frame, 40)
	UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 0),
		Size = UDim2.new(1, -20, 1, 0),
		TextSize = 12,
		TextColor3 = Config.Theme.TextDim,
		Text = "H = headlights · L = lock · sit in your car to respray",
	}, garageHint)

	for _, vehicleId in ipairs(ownedVehicles) do
		local definition = VehicleDefinitions.get(vehicleId)
		if definition then
			local row = makeRow(list :: Frame, 64)
			UIBuilder.label({
				Position = UDim2.new(0, 10, 0, 6),
				Size = UDim2.new(0.6, 0, 0, 24),
				Font = Config.Theme.Font,
				TextSize = 16,
				Text = definition.Name,
			}, row)
			UIBuilder.label({
				Position = UDim2.new(0, 10, 0, 32),
				Size = UDim2.new(0.6, 0, 0, 22),
				TextSize = 12,
				TextColor3 = Config.Theme.TextDim,
				Text = definition.Class .. " · top " .. tostring(definition.TopSpeed) .. " mph",
			}, row)
			local spawnButton = UIBuilder.button({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.new(0, 90, 0, 34),
				Text = "SPAWN",
				BackgroundColor3 = Config.Theme.Accent,
				TextColor3 = Color3.fromRGB(20, 20, 20),
			}, row)
			spawnButton.MouseButton1Click:Connect(function()
				vehicleRemote:FireServer("Spawn", vehicleId)
				UIBuilder.playSound("MenuClick")
			end)
			local despawnButton = UIBuilder.button({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -108, 0.5, 0),
				Size = UDim2.new(0, 90, 0, 34),
				Text = "STORE",
				BackgroundColor3 = Config.Theme.PanelLight,
			}, row)
			despawnButton.MouseButton1Click:Connect(function()
				local character = player.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				local seat = humanoid and humanoid.SeatPart
				local model = seat and seat:FindFirstAncestorOfClass("Model")
				if model and model:GetAttribute("IsVehicle") then
					vehicleRemote:FireServer("Despawn", model)
				else
					UIBuilder.notify("Sit in the vehicle you want to store", "info")
				end
			end)
		end
	end
end

local function buildBankPage(page: Frame)
	local infoLabel = UIBuilder.label({
		Position = UDim2.new(0, 4, 0, 0),
		Size = UDim2.new(1, -8, 0, 24),
		Font = Config.Theme.Font,
		TextSize = 16,
		Text = "Loading balances…",
	}, page)
	infoLabel.Name = "Balances"

	local amountBox = UIBuilder.create("TextBox", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = Config.Theme.PanelLight,
		TextColor3 = Config.Theme.Text,
		Font = Config.Theme.Font,
		TextSize = 18,
		PlaceholderText = "Enter amount…",
		Text = "",
		ClearTextOnFocus = false,
	}, page) :: TextBox
	UIBuilder.corner(amountBox, 6)

	local quickRow = UIBuilder.create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 36),
	}, page)
	UIBuilder.create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
	}, quickRow)
	for _, amount in ipairs({ 100, 500, 1000, 5000 }) do
		local quick = UIBuilder.button({
			Size = UDim2.new(0.25, -6, 1, 0),
			Text = "$" .. amount,
			BackgroundColor3 = Config.Theme.PanelLight,
		}, quickRow)
		quick.MouseButton1Click:Connect(function()
			amountBox.Text = tostring(amount)
		end)
	end

	local buttonRow = UIBuilder.create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 44),
	}, page)
	UIBuilder.create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
	}, buttonRow)

	local depositButton = UIBuilder.button({
		Size = UDim2.new(0.5, -3, 1, 0),
		Text = "DEPOSIT",
		BackgroundColor3 = Config.Theme.Success,
		TextColor3 = Color3.fromRGB(15, 25, 18),
	}, buttonRow)
	depositButton.MouseButton1Click:Connect(function()
		local amount = tonumber(amountBox.Text)
		if not amount then
			UIBuilder.notify("Enter a valid amount", "error")
			return
		end
		local ok, message = economyQuery:InvokeServer("Deposit", amount)
		UIBuilder.notify(message, ok and "success" or "error")
	end)

	local withdrawButton = UIBuilder.button({
		Size = UDim2.new(0.5, -3, 1, 0),
		Text = "WITHDRAW",
		BackgroundColor3 = Config.Theme.AccentAlt,
		TextColor3 = Color3.fromRGB(15, 22, 30),
	}, buttonRow)
	withdrawButton.MouseButton1Click:Connect(function()
		local amount = tonumber(amountBox.Text)
		if not amount then
			UIBuilder.notify("Enter a valid amount", "error")
			return
		end
		local ok, message = economyQuery:InvokeServer("Withdraw", amount)
		UIBuilder.notify(message, ok and "success" or "error")
	end)

	local hint = UIBuilder.label({
		Position = UDim2.new(0, 4, 0, 140),
		Size = UDim2.new(1, -8, 0, 60),
		TextSize = 12,
		TextColor3 = Config.Theme.TextDim,
		TextWrapped = true,
		Text = "ATMs around the map open this window. You can also pay other players from the Players tab, or drop cash with /drop later.",
	}, page)
end

refreshBankPage = function()
	local page = pages["Bank"]
	if not page then
		return
	end
	local label = page:FindFirstChild("Balances")
	if label and label:IsA("TextLabel") then
		local ok, data = economyQuery:InvokeServer("Balances")
		if ok and type(data) == "table" then
			label.Text = "CASH " .. Util.formatMoney(data.Cash) .. "   ·   BANK " .. Util.formatMoney(data.Bank)
		end
	end
end

local function wardrobeRow(list: Frame, title: string, price: number, owned: boolean, actionText: string, onAction: () -> ())
	local row = makeRow(list, 52)
	UIBuilder.label({
		Position = UDim2.new(0, 10, 0.5, -11),
		Size = UDim2.new(0.6, 0, 0, 22),
		Font = Config.Theme.Font,
		TextSize = 14,
		Text = title .. (price > 0 and ("   ·   $" .. price) or ""),
	}, row)
	local button = UIBuilder.button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, 110, 0, 34),
		Text = actionText,
		BackgroundColor3 = owned and Config.Theme.Accent or Config.Theme.PanelLight,
		TextColor3 = owned and Color3.fromRGB(20, 20, 20) or Config.Theme.Text,
	}, row)
	button.MouseButton1Click:Connect(onAction)
end

local function buildWardrobePage(page: Frame)
	local list = UIBuilder.scrollingFrame({ Size = UDim2.new(1, 0, 1, 0) }, page)
	list.Name = "WardrobeList"

	local sectionLabel = UIBuilder.label({
		Position = UDim2.new(0, 4, 0, 0),
		Size = UDim2.new(1, -8, 0, 22),
		Font = Config.Theme.Font,
		TextSize = 13,
		TextColor3 = Config.Theme.TextDim,
		Text = "SKIN TONE",
		LayoutOrder = 0,
	}, list :: Frame)

	for index, tone in ipairs(ClothingDefinitions.SkinTones) do
		local row = makeRow(list :: Frame, 40)
		row.LayoutOrder = index
		local swatch = UIBuilder.create("Frame", {
			Position = UDim2.new(0, 10, 0.5, -11),
			Size = UDim2.new(0, 22, 0, 22),
			BackgroundColor3 = tone.Color,
			BorderSizePixel = 0,
		}, row)
		UIBuilder.corner(swatch, 11)
		UIBuilder.label({
			Position = UDim2.new(0, 44, 0.5, -11),
			Size = UDim2.new(0.6, 0, 0, 22),
			Font = Config.Theme.Font,
			TextSize = 14,
			Text = tone.Name,
		}, row)
		local button = UIBuilder.button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0, 110, 0, 30),
			Text = "APPLY",
		}, row)
		button.MouseButton1Click:Connect(function()
			characterRemote:FireServer("Skin", index)
			UIBuilder.notify("Skin tone applied", "success")
		end)
	end
end

refreshWardrobePage = function()
	local page = pages["Wardrobe"]
	if not page then
		return
	end
	local list = page:FindFirstChild("WardrobeList")
	if not list then
		return
	end
	-- clear dynamic rows (skin tone section stays, index <= #SkinTones + 1 label)
	local children: {Instance} = {}
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then
			table.insert(children, child)
		end
	end
	for _, child in ipairs(children) do
		child:Destroy()
	end

	local hairLabel = UIBuilder.label({
		Position = UDim2.new(0, 4, 0, 0),
		Size = UDim2.new(1, -8, 0, 22),
		Font = Config.Theme.Font,
		TextSize = 13,
		TextColor3 = Config.Theme.TextDim,
		Text = "HAIRCUTS (barber)",
		LayoutOrder = 50,
	}, list)
	local hairOrder = 51
	for _, hair in ipairs(ClothingDefinitions.Hairstyles) do
		wardrobeRow(list :: Frame, hair.Name, hair.Price, false, "BUY+SET", function()
			characterRemote:FireServer("Buy", hair.Id)
			task.wait(0.1)
			characterRemote:FireServer("Hair", hair.Id)
			UIBuilder.notify("Haircut changed", "success")
		end)
		local row = list:GetChildren()[#list:GetChildren()]
		if row and row:IsA("Frame") then
			row.LayoutOrder = hairOrder
			hairOrder += 1
		end
	end

	local colorLabel = UIBuilder.label({
		Position = UDim2.new(0, 4, 0, 0),
		Size = UDim2.new(1, -8, 0, 22),
		Font = Config.Theme.Font,
		TextSize = 13,
		TextColor3 = Config.Theme.TextDim,
		Text = "HAIR COLOUR",
		LayoutOrder = 90,
	}, list)
	local colorOrder = 91
	for index, colorDef in ipairs(ClothingDefinitions.HairColors) do
		local row = makeRow(list :: Frame, 36)
		row.LayoutOrder = colorOrder
		colorOrder += 1
		local swatch = UIBuilder.create("Frame", {
			Position = UDim2.new(0, 10, 0.5, -9),
			Size = UDim2.new(0, 18, 0, 18),
			BackgroundColor3 = colorDef.Color,
			BorderSizePixel = 0,
		}, row)
		UIBuilder.corner(swatch, 9)
		UIBuilder.label({
			Position = UDim2.new(0, 40, 0.5, -10),
			Size = UDim2.new(0.6, 0, 0, 20),
			Font = Config.Theme.Font,
			TextSize = 13,
			Text = colorDef.Name,
		}, row)
		local button = UIBuilder.button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0, 110, 0, 28),
			Text = "APPLY",
		}, row)
		button.MouseButton1Click:Connect(function()
			characterRemote:FireServer("HairColor", index)
		end)
	end

	local clothingLabel = UIBuilder.label({
		Position = UDim2.new(0, 4, 0, 0),
		Size = UDim2.new(1, -8, 0, 22),
		Font = Config.Theme.Font,
		TextSize = 13,
		TextColor3 = Config.Theme.TextDim,
		Text = "CLOTHING (clothing store)",
		LayoutOrder = 130,
	}, list)
	local clothingOrder = 131
	for _, item in ipairs(ClothingDefinitions.getAll()) do
		if item.Type == "Accessory" and item.Kind == "Trainers" then
			continue
		end
		wardrobeRow(list :: Frame, item.Name .. "  (" .. item.Type .. ")", item.Price, false, "BUY+WEAR", function()
			characterRemote:FireServer("Buy", item.Id)
			task.wait(0.1)
			characterRemote:FireServer("Wear", item.Id)
			UIBuilder.notify(item.Name .. " equipped", "success")
		end)
		local row = list:GetChildren()[#list:GetChildren()]
		if row and row:IsA("Frame") then
			row.LayoutOrder = clothingOrder
			clothingOrder += 1
		end
	end
end

local function buildShopPage(page: Frame)
	local list = UIBuilder.scrollingFrame({ Size = UDim2.new(1, 0, 1, 0) }, page)
	list.Name = "ShopList"
end

refreshShopPage = function()
	local page = pages["Shop"]
	if not page then
		return
	end
	local list = page:FindFirstChild("ShopList")
	if not list then
		return
	end
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end

	local function addHeading(text: string, order: number)
		local label = UIBuilder.label({
			Position = UDim2.new(0, 4, 0, 0),
			Size = UDim2.new(1, -8, 0, 22),
			Font = Config.Theme.Font,
			TextSize = 13,
			TextColor3 = Config.Theme.TextDim,
			Text = text,
			LayoutOrder = order,
		}, list)
	end

	if currentShopKey == "GunShop" then
		addHeading("SIDEARMS", 0)
		local order = 1
		for _, weapon in ipairs(WeaponDefinitions.getByCategory("Pistol")) do
			wardrobeRow(list :: Frame, weapon.Name, weapon.Price, false, "BUY", function()
				local ok, message = shopQuery:InvokeServer("Weapon", weapon.Id)
				UIBuilder.notify(message, ok and "success" or "error")
			end)
			local row = list:GetChildren()[#list:GetChildren()]
			if row and row:IsA("Frame") then
				row.LayoutOrder = order
				order += 1
			end
		end
		addHeading("SHOTGUNS", 50)
		order = 51
		for _, weapon in ipairs(WeaponDefinitions.getByCategory("Shotgun")) do
			wardrobeRow(list :: Frame, weapon.Name, weapon.Price, false, "BUY", function()
				local ok, message = shopQuery:InvokeServer("Weapon", weapon.Id)
				UIBuilder.notify(message, ok and "success" or "error")
			end)
			local row = list:GetChildren()[#list:GetChildren()]
			if row and row:IsA("Frame") then
				row.LayoutOrder = order
				order += 1
			end
		end
		addHeading("SMGs", 90)
		order = 91
		for _, weapon in ipairs(WeaponDefinitions.getByCategory("SMG")) do
			wardrobeRow(list :: Frame, weapon.Name, weapon.Price, false, "BUY", function()
				local ok, message = shopQuery:InvokeServer("Weapon", weapon.Id)
				UIBuilder.notify(message, ok and "success" or "error")
			end)
			local row = list:GetChildren()[#list:GetChildren()]
			if row and row:IsA("Frame") then
				row.LayoutOrder = order
				order += 1
			end
		end
		addHeading("RIFLES", 130)
		order = 131
		for _, weapon in ipairs(WeaponDefinitions.getByCategory("Rifle")) do
			wardrobeRow(list :: Frame, weapon.Name, weapon.Price, false, "BUY", function()
				local ok, message = shopQuery:InvokeServer("Weapon", weapon.Id)
				UIBuilder.notify(message, ok and "success" or "error")
			end)
			local row = list:GetChildren()[#list:GetChildren()]
			if row and row:IsA("Frame") then
				row.LayoutOrder = order
				order += 1
			end
		end
		addHeading("MELEE", 170)
		order = 171
		for _, weapon in ipairs(WeaponDefinitions.getByCategory("Melee")) do
			if weapon.Id == "melee_fists" then
				continue
			end
			wardrobeRow(list :: Frame, weapon.Name, weapon.Price, false, "BUY", function()
				local ok, message = shopQuery:InvokeServer("Weapon", weapon.Id)
				UIBuilder.notify(message, ok and "success" or "error")
			end)
			local row = list:GetChildren()[#list:GetChildren()]
			if row and row:IsA("Frame") then
				row.LayoutOrder = order
				order += 1
			end
		end
	elseif currentShopKey == "ConvenienceStore" then
		addHeading("CORNER SHOP", 0)
		local order = 1
		for _, item in ipairs(ItemDefinitions.getAll()) do
			wardrobeRow(list :: Frame, item.Icon .. " " .. item.Name, item.Price, false, "BUY", function()
				local ok, message = shopQuery:InvokeServer("Item", item.Id)
				UIBuilder.notify(message, ok and "success" or "error")
			end)
			local row = list:GetChildren()[#list:GetChildren()]
			if row and row:IsA("Frame") then
				row.LayoutOrder = order
				order += 1
			end
		end
	end
end

local function buildPlayersPage(page: Frame)
	local list = UIBuilder.scrollingFrame({ Size = UDim2.new(1, 0, 1, 0) }, page)
	list.Name = "PlayersList"
end

refreshPlayersPage = function()
	local page = pages["Players"]
	if not page then
		return
	end
	local list = page:FindFirstChild("PlayersList")
	if not list then
		return
	end
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			local row = makeRow(list :: Frame, 52)
			UIBuilder.label({
				Position = UDim2.new(0, 10, 0.5, -11),
				Size = UDim2.new(0.55, 0, 0, 22),
				Font = Config.Theme.Font,
				TextSize = 14,
				Text = other.DisplayName .. " (@" .. other.Name .. ")",
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, row)

			local payButton = UIBuilder.button({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.new(0, 80, 0, 34),
				Text = "PAY",
				BackgroundColor3 = Config.Theme.Success,
				TextColor3 = Color3.fromRGB(15, 25, 18),
			}, row)
			payButton.MouseButton1Click:Connect(function()
				Menus.promptCash(other.Name)
			end)

			local tradeButton = UIBuilder.button({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -98, 0.5, 0),
				Size = UDim2.new(0, 80, 0, 34),
				Text = "TRADE",
			}, row)
			tradeButton.MouseButton1Click:Connect(function()
				interactionRemote:FireServer("TradeRequest", other.Name)
			end)
		end
	end
end

local function buildSettingsPage(page: Frame)
	local list = UIBuilder.scrollingFrame({ Size = UDim2.new(1, 0, 1, 0) }, page)

	local keysRow = makeRow(list :: Frame, 200)
	keysRow.Name = "KeysRow"
	UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 8),
		Size = UDim2.new(1, -20, 0, 20),
		Font = Config.Theme.Font,
		TextSize = 14,
		TextColor3 = Config.Theme.Accent,
		Text = "CONTROLS",
	}, keysRow)
	UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 32),
		Size = UDim2.new(1, -20, 1, -40),
		TextSize = 13,
		TextWrapped = true,
		TextColor3 = Config.Theme.TextDim,
		Text = "M1 — punch / fire\nF — heavy punch\nC (hold) — block\nQ — dodge\nR — reload\nTAB — this menu\nM — inventory\nH — headlights (in car)\nL — lock/unlock your cars\nE — interact with prompts",
	}, keysRow)
end

-- ================================================================ trade UI

local function buildTradeFrame()
	local gui = UIBuilder.getRoot()
	local frame = UIBuilder.panel({
		Name = "TradeWindow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 620, 0, 420),
		BackgroundColor3 = Config.Theme.Background,
		Visible = false,
		ZIndex = 20,
	}, gui)
	tradeFrame = frame
	UIBuilder.stroke(frame, Config.Theme.Accent, 1)

	local title = UIBuilder.label({
		Position = UDim2.new(0, 16, 0, 10),
		Size = UDim2.new(1, -32, 0, 26),
		Font = Config.Theme.Font,
		TextSize = 18,
		Text = "TRADE",
	}, frame)

	local theirPanel = UIBuilder.panel({
		Position = UDim2.new(0, 16, 0, 44),
		Size = UDim2.new(0.48, -16, 0, 110),
		BackgroundColor3 = Config.Theme.Panel,
	}, frame)
	UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 6),
		Size = UDim2.new(1, -20, 0, 20),
		Font = Config.Theme.Font,
		TextSize = 13,
		TextColor3 = Config.Theme.TextDim,
		Text = "THEIR OFFER",
	}, theirPanel)
	tradeTheirSummary = UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 30),
		Size = UDim2.new(1, -20, 1, -40),
		TextSize = 13,
		TextWrapped = true,
		Text = "—",
	}, theirPanel)

	local myPanel = UIBuilder.panel({
		Position = UDim2.new(0.52, 0, 0, 44),
		Size = UDim2.new(0.48, -16, 0, 110),
		BackgroundColor3 = Config.Theme.Panel,
	}, frame)
	UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 6),
		Size = UDim2.new(1, -20, 0, 20),
		Font = Config.Theme.Font,
		TextSize = 13,
		TextColor3 = Config.Theme.TextDim,
		Text = "YOUR CASH OFFER",
	}, myPanel)
	tradeMyCashBox = UIBuilder.create("TextBox", {
		Position = UDim2.new(0, 10, 0, 30),
		Size = UDim2.new(1, -20, 0, 36),
		BackgroundColor3 = Config.Theme.PanelLight,
		TextColor3 = Config.Theme.Text,
		Font = Config.Theme.Font,
		TextSize = 16,
		PlaceholderText = "Cash amount…",
		Text = "",
		ClearTextOnFocus = false,
	}, myPanel) :: TextBox
	tradeMyCashBox:GetPropertyChangedSignal("Text"):Connect(function()
		local amount = tonumber(tradeMyCashBox.Text) or 0
		interactionRemote:FireServer("TradeUpdate", {}, amount)
	end)

	local itemList = UIBuilder.scrollingFrame({
		Position = UDim2.new(0, 16, 0, 166),
		Size = UDim2.new(1, -32, 1, -230),
	}, frame)
	itemList.Name = "TradeItems"

	local readyButton = UIBuilder.button({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -14),
		Size = UDim2.new(0.4, -8, 0, 42),
		Text = "READY",
		BackgroundColor3 = Config.Theme.Success,
		TextColor3 = Color3.fromRGB(15, 25, 18),
	}, frame)
	readyButton.MouseButton1Click:Connect(function()
		local items: {[string]: number} = {}
		for itemId, _ in pairs(tradeMySelection) do
			for _, entry in ipairs(inventoryData.Items) do
				if entry.Id == itemId then
					items[itemId] = entry.Count
				end
			end
		end
		local cash = tonumber(tradeMyCashBox.Text) or 0
		interactionRemote:FireServer("TradeUpdate", items, cash)
		interactionRemote:FireServer("TradeReady")
	end)

	local cancelButton = UIBuilder.button({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -14),
		Size = UDim2.new(0.4, -8, 0, 42),
		Text = "CANCEL",
		BackgroundColor3 = Config.Theme.Danger,
	}, frame)
	cancelButton.MouseButton1Click:Connect(function()
		interactionRemote:FireServer("TradeCancel")
		Menus.closeTrade()
	end)
end

function Menus.openTrade(partnerName: string)
	tradePartner = partnerName
	tradeMySelection = {}
	if not tradeFrame then
		buildTradeFrame()
	end
	local title = tradeFrame:FindFirstChildOfClass("TextLabel")
	if title then
		title.Text = "TRADE WITH @" .. string.upper(partnerName)
	end
	if tradeFrame then
		tradeFrame.Visible = true
	end
	Menus.refreshTradeItems()
end

function Menus.closeTrade()
	tradePartner = nil
	tradeMySelection = {}
	if tradeFrame then
		tradeFrame.Visible = false
	end
end

function Menus.refreshTradeItems()
	if not tradeFrame then
		return
	end
	local list = tradeFrame:FindFirstChild("TradeItems")
	if not list or not list:IsA("ScrollingFrame") then
		return
	end
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for _, entry in ipairs(inventoryData.Items) do
		local item = ItemDefinitions.get(entry.Id)
		local weapon = WeaponDefinitions.get(entry.Id)
		local name = item and item.Name or (weapon and weapon.Name or entry.Id)
		local row = makeRow(list, 40)
		local selected = tradeMySelection[entry.Id] == true
		row.BackgroundColor3 = selected and Color3.fromRGB(50, 90, 60) or Config.Theme.PanelLight
		UIBuilder.label({
			Position = UDim2.new(0, 10, 0.5, -10),
			Size = UDim2.new(0.8, 0, 0, 20),
			Font = Config.Theme.Font,
			TextSize = 13,
			Text = name .. (entry.Count > 1 and (" x" .. entry.Count) or ""),
		}, row)
		row.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				tradeMySelection[entry.Id] = not tradeMySelection[entry.Id]
				Menus.refreshTradeItems()
				local items: {[string]: number} = {}
				for itemId, _ in pairs(tradeMySelection) do
					for _, e in ipairs(inventoryData.Items) do
						if e.Id == itemId then
							items[itemId] = e.Count
						end
					end
				end
				local cash = tonumber(tradeMyCashBox and tradeMyCashBox.Text or "0") or 0
				interactionRemote:FireServer("TradeUpdate", items, cash)
			end
		end)
	end
end

function Menus.incomingTrade(fromName: string)
	local gui = UIBuilder.getRoot()
	local existing = gui:FindFirstChild("TradeRequestPrompt")
	if existing then
		existing:Destroy()
	end
	local prompt = UIBuilder.panel({
		Name = "TradeRequestPrompt",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 120),
		Size = UDim2.new(0, 340, 0, 100),
		BackgroundColor3 = Config.Theme.Background,
		ZIndex = 30,
	}, gui)
	UIBuilder.stroke(prompt, Config.Theme.Accent, 1)
	UIBuilder.label({
		Position = UDim2.new(0, 12, 0, 8),
		Size = UDim2.new(1, -24, 0, 30),
		Font = Config.Theme.Font,
		TextSize = 15,
		Text = "@" .. fromName .. " wants to trade",
	}, prompt)
	local accept = UIBuilder.button({
		Position = UDim2.new(0, 12, 0, 48),
		Size = UDim2.new(0.5, -18, 0, 38),
		Text = "ACCEPT",
		BackgroundColor3 = Config.Theme.Success,
		TextColor3 = Color3.fromRGB(15, 25, 18),
	}, prompt)
	accept.MouseButton1Click:Connect(function()
		interactionRemote:FireServer("TradeAccept")
		prompt:Destroy()
	end)
	local decline = UIBuilder.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 48),
		Size = UDim2.new(0.5, -18, 0, 38),
		Text = "DECLINE",
		BackgroundColor3 = Config.Theme.Danger,
	}, prompt)
	decline.MouseButton1Click:Connect(function()
		interactionRemote:FireServer("TradeDecline")
		prompt:Destroy()
	end)
end

function Menus.promptCash(targetName: string)
	local gui = UIBuilder.getRoot()
	local existing = gui:FindFirstChild("CashPrompt")
	if existing then
		existing:Destroy()
	end
	local prompt = UIBuilder.panel({
		Name = "CashPrompt",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 320, 0, 150),
		BackgroundColor3 = Config.Theme.Background,
		ZIndex = 30,
	}, gui)
	UIBuilder.stroke(prompt, Config.Theme.Accent, 1)
	UIBuilder.label({
		Position = UDim2.new(0, 12, 0, 10),
		Size = UDim2.new(1, -24, 0, 26),
		Font = Config.Theme.Font,
		TextSize = 15,
		Text = "Pay @" .. targetName,
	}, prompt)
	local box = UIBuilder.create("TextBox", {
		Position = UDim2.new(0, 12, 0, 44),
		Size = UDim2.new(1, -24, 0, 38),
		BackgroundColor3 = Config.Theme.PanelLight,
		TextColor3 = Config.Theme.Text,
		Font = Config.Theme.Font,
		TextSize = 16,
		PlaceholderText = "Amount…",
		Text = "",
		ClearTextOnFocus = false,
	}, prompt) :: TextBox
	local send = UIBuilder.button({
		Position = UDim2.new(0, 12, 0, 94),
		Size = UDim2.new(0.5, -18, 0, 38),
		Text = "SEND",
		BackgroundColor3 = Config.Theme.Success,
		TextColor3 = Color3.fromRGB(15, 25, 18),
	}, prompt)
	send.MouseButton1Click:Connect(function()
		local amount = tonumber(box.Text)
		if amount and amount > 0 then
			interactionRemote:FireServer("Give", targetName, amount)
		end
		prompt:Destroy()
	end)
	local cancel = UIBuilder.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 94),
		Size = UDim2.new(0.5, -18, 0, 38),
		Text = "CANCEL",
		BackgroundColor3 = Config.Theme.PanelLight,
	}, prompt)
	cancel.MouseButton1Click:Connect(function()
		prompt:Destroy()
	end)
end

-- ================================================================ scaffold build

local function buildWindow()
	local gui = UIBuilder.getRoot()

	window = UIBuilder.panel({
		Name = "NeighboursMenu",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 640, 0, 460),
		BackgroundColor3 = Config.Theme.Background,
		Visible = false,
		ZIndex = 10,
	}, gui) :: Frame
	UIBuilder.stroke(window, Config.Theme.Accent, 1)

	local title = UIBuilder.label({
		Position = UDim2.new(0, 16, 0, 10),
		Size = UDim2.new(1, -32, 0, 28),
		Font = Config.Theme.Font,
		TextSize = 20,
		TextColor3 = Config.Theme.Accent,
		Text = Config.GameName,
	}, window)

	local closeButton = UIBuilder.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		Size = UDim2.new(0, 30, 0, 30),
		Text = "✕",
		BackgroundColor3 = Config.Theme.PanelLight,
	}, window)
	closeButton.MouseButton1Click:Connect(function()
		window.Visible = false
	end)

	local tabBar = UIBuilder.create("Frame", {
		Name = "TabBar",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 0, 46),
		Size = UDim2.new(1, -24, 0, 34),
	}, window)
	UIBuilder.create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 4),
	}, tabBar)

	local content = UIBuilder.create("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 0, 88),
		Size = UDim2.new(1, -24, 1, -100),
	}, window)

	local tabDefs = {
		{ "Inventory", "INVENTORY" },
		{ "Garage", "GARAGE" },
		{ "Bank", "BANK" },
		{ "Wardrobe", "WARDROBE" },
		{ "Shop", "SHOP" },
		{ "Players", "PLAYERS" },
		{ "Settings", "SETTINGS" },
	}

	for index, def in ipairs(tabDefs) do
		local tabButton = UIBuilder.button({
			Size = UDim2.new(0, (640 - 24) / #tabDefs - 4, 1, 0),
			Text = def[2],
			BackgroundColor3 = Config.Theme.Panel,
			TextColor3 = Config.Theme.TextDim,
			TextSize = 12,
		}, tabBar)
		tabButtons[def[1]] = tabButton

		local page = UIBuilder.create("Frame", {
			Name = def[1] .. "Page",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 0),
			Visible = false,
		}, content)
		pages[def[1]] = page

		tabButton.MouseButton1Click:Connect(function()
			UIBuilder.playSound("MenuClick")
			setPage(def[1])
		end)

		if def[1] == "Inventory" then
			buildInventoryPage(page)
		elseif def[1] == "Garage" then
			buildGaragePage(page)
		elseif def[1] == "Bank" then
			buildBankPage(page)
		elseif def[1] == "Wardrobe" then
			buildWardrobePage(page)
		elseif def[1] == "Shop" then
			buildShopPage(page)
		elseif def[1] == "Players" then
			buildPlayersPage(page)
		elseif def[1] == "Settings" then
			buildSettingsPage(page)
		end
	end
end

-- ================================================================ public data hooks

function Menus.updateInventory(data: any)
	if type(data) ~= "table" then
		return
	end
	inventoryData = {
		Items = data.Items or {},
		Ammo = data.Ammo or { Light = 0, Shell = 0 },
		Equipped = data.Equipped,
		Mag = data.Mag,
	}
	refreshInventoryPage()
	if currentPage == "Garage" then
		refreshGaragePage()
	end
end

function Menus.updateProfile(data: any)
	if type(data) ~= "table" then
		return
	end
	ownedVehicles = data.OwnedVehicles or {}
	vehicleColors = data.VehicleColors or {}
	if currentPage == "Garage" then
		refreshGaragePage()
	end
end

-- ================================================================ lifecycle

function Menus.start(_controllers: {[string]: any})
	UIBuilder = _controllers["UIBuilder"]
	interactionRemote = Remotes.getEvent("Interaction") :: RemoteEvent
	vehicleRemote = Remotes.getEvent("Vehicle") :: RemoteEvent
	inventoryRemote = Remotes.getEvent("Inventory") :: RemoteEvent
	economyQuery = Remotes.getFunction("EconomyQuery") :: RemoteFunction
	shopQuery = Remotes.getFunction("Shop") :: RemoteFunction
	characterRemote = Remotes.getEvent("CharacterCustom") :: RemoteEvent

	buildWindow()

	-- refresh the shop / wardrobe when opened via HUD events
	local hudRemote = Remotes.getEvent("HUDState") :: RemoteEvent
	hudRemote.OnClientEvent:Connect(function(kind, a)
		if kind == "OpenShop" then
			refreshShopPage()
		elseif kind == "OpenGarage" then
			refreshGaragePage()
		end
	end)

	-- profile data arrives via HUDState; mirror it for the garage
	hudRemote.OnClientEvent:Connect(function(kind, data)
		if kind == "Profile" and type(data) == "table" then
			Menus.updateProfile(data)
		end
	end)

	-- live trade state from the server
	interactionRemote.OnClientEvent:Connect(function(kind, state)
		if kind == "TradeState" and type(state) == "table" and tradeFrame and tradeFrame.Visible then
			if tradeTheirSummary then
				local theirItems: {[string]: number} = state.YourSide == "From" and (state.ToItems or {}) or (state.FromItems or {})
				local theirCash = state.YourSide == "From" and (state.ToCash or 0) or (state.FromCash or 0)
				local theirReady = state.YourSide == "From" and (state.ToReady or false) or (state.FromReady or false)
				local parts: {string} = {}
				for itemId, count in pairs(theirItems) do
					table.insert(parts, tostring(count) .. "x " .. itemId)
				end
				if theirCash > 0 then
					table.insert(parts, "$" .. theirCash)
				end
				local text = #parts > 0 and table.concat(parts, ", ") or "—"
				if theirReady then
					text ..= "   ✔ READY"
				end
				tradeTheirSummary.Text = text
			end
		end
	end)
end

return Menus
