--!strict
-- NEIGHBOURS // ShopService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Gun shop, clothing store, barber shop and convenience store: prompts on map counters
-- open the matching client UI, purchases run through a validated RemoteFunction.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local WeaponDefinitions = require(Shared:WaitForChild("WeaponDefinitions"))
local ItemDefinitions = require(Shared:WaitForChild("ItemDefinitions"))
local ClothingDefinitions = require(Shared:WaitForChild("ClothingDefinitions"))

local ShopService = {}

local DataServiceModule: any = nil
local InventoryService: any = nil

local ShopQuery: RemoteFunction

local function attachShopPrompt(part: BasePart, objectText: string, uiKey: string)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "NeighboursShopPrompt_" .. uiKey
	prompt.ActionText = "Browse"
	prompt.ObjectText = objectText
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 9
	prompt.HoldDuration = 0.15
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function(player)
		local hud = Remotes.getEvent("HUDState")
		if hud then
			hud:FireClient(player, "OpenShop", uiKey)
		end
	end)
end

local function purchase(player: Player, kind: string, itemId: string): (boolean, string)
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return false, "Loading…"
	end

	if kind == "Weapon" then
		local weapon = WeaponDefinitions.get(itemId)
		if not weapon or weapon.Category == "Melee" then
			return false, "Not for sale"
		end
		if InventoryService.hasItem(player, itemId) then
			return false, "You already own the " .. weapon.Name
		end
		if profile.Cash < weapon.Price then
			return false, "Not enough cash"
		end
		if not DataServiceModule.tryRemoveCash(player, weapon.Price) then
			return false, "Not enough cash"
		end
		InventoryService.addItem(player, itemId, 1)
		return true, "Bought " .. weapon.Name .. " (check your inventory)"
	elseif kind == "Item" then
		local item = ItemDefinitions.get(itemId)
		if not item then
			return false, "Not for sale"
		end
		if profile.Cash < item.Price then
			return false, "Not enough cash"
		end
		if not item.Stackable and InventoryService.hasItem(player, itemId) then
			return false, "You already have one"
		end
		if not DataServiceModule.tryRemoveCash(player, item.Price) then
			return false, "Not enough cash"
		end
		InventoryService.addItem(player, itemId, 1)
		return true, "Bought " .. item.Name
	elseif kind == "Clothing" then
		-- routed through CharacterService for ownership + wearing
		local CharacterService = require(script.Parent:WaitForChild("CharacterService"))
		CharacterService.handleBuyPublic(player, itemId)
		return true, "Check your wardrobe"
	end
	return false, "Unknown purchase"
end

-- ================================================================ registration API

function ShopService.registerGunShop(counter: BasePart)
	attachShopPrompt(counter, "Gun Shop", "GunShop")
end

function ShopService.registerClothingStore(counter: BasePart)
	attachShopPrompt(counter, "Clothing Store", "ClothingStore")
end

function ShopService.registerBarberShop(counter: BasePart)
	attachShopPrompt(counter, "Barber Shop", "BarberShop")
end

function ShopService.registerConvenienceStore(counter: BasePart)
	attachShopPrompt(counter, "Corner Shop", "ConvenienceStore")
end

-- ================================================================ lifecycle

function ShopService.wire(dataService: any, services: {[string]: any})
	DataServiceModule = dataService
	InventoryService = services["InventoryService"]
end

function ShopService.start()
	ShopQuery = Remotes.getFunction("Shop") :: RemoteFunction

	ShopQuery.OnServerInvoke = function(player, kind, itemId)
		if type(kind) ~= "string" or type(itemId) ~= "string" then
			return false, "Bad request"
		end
		return purchase(player, kind, itemId)
	end
end

return ShopService
