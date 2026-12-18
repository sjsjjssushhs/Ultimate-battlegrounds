--!strict
-- NEIGHBOURS // InventoryService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Server-authoritative inventory: weapons and items live in the player's saved profile.
-- Equipping melee/guns is delegated to WeaponService; consumables are used here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local WeaponDefinitions = require(Shared:WaitForChild("WeaponDefinitions"))
local ItemDefinitions = require(Shared:WaitForChild("ItemDefinitions"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))

local InventoryService = {}

local DataServiceModule: any = nil
local WeaponService: any = nil
local CombatService: any = nil

local InventoryRemote: RemoteEvent

-- ================================================================ item helpers

function InventoryService.addItem(player: Player, itemId: string, count: number?): boolean
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return false
	end
	count = count or 1
	local item = ItemDefinitions.get(itemId)
	local weapon = WeaponDefinitions.get(itemId)
	if not item and not weapon then
		return false
	end
	local stackable = (item and item.Stackable ~= false) or false
	if stackable then
		for _, entry in ipairs(profile.Inventory) do
			if entry.Id == itemId then
				entry.Count += count :: number
				DataServiceModule.markDirty(player)
				InventoryService.syncInventory(player)
				return true
			end
		end
	end
	table.insert(profile.Inventory, { Id = itemId, Count = count :: number })
	DataServiceModule.markDirty(player)
	InventoryService.syncInventory(player)
	return true
end

function InventoryService.countItem(player: Player, itemId: string): number
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return 0
	end
	for _, entry in ipairs(profile.Inventory) do
		if entry.Id == itemId then
			return entry.Count
		end
	end
	return 0
end

function InventoryService.hasItem(player: Player, itemId: string): boolean
	return InventoryService.countItem(player, itemId) > 0
end

function InventoryService.removeItem(player: Player, itemId: string, count: number?): boolean
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return false
	end
	count = count or 1
	for index, entry in ipairs(profile.Inventory) do
		if entry.Id == itemId then
			if entry.Count < (count :: number) then
				return false
			end
			entry.Count -= (count :: number)
			if entry.Count <= 0 then
				table.remove(profile.Inventory, index)
				-- unequip if it was equipped
				WeaponService.forceUnequip(player, itemId)
			end
			DataServiceModule.markDirty(player)
			InventoryService.syncInventory(player)
			return true
		end
	end
	return false
end

function InventoryService.syncInventory(player: Player)
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return
	end
	local remote = Remotes.getEvent("Inventory")
	if remote then
		remote:FireClient(player, "Sync", {
			Items = profile.Inventory,
			Ammo = profile.Ammo,
			Equipped = WeaponService.getEquipped(player),
			Mag = WeaponService.getMagCount(player),
		})
	end
end

-- ================================================================ actions

local function handleEquip(player: Player, itemId: any)
	if type(itemId) ~= "string" then
		return
	end
	if not InventoryService.hasItem(player, itemId) then
		return
	end
	local weapon = WeaponDefinitions.get(itemId)
	if weapon then
		WeaponService.equip(player, weapon.Id)
	else
		local item = ItemDefinitions.get(itemId)
		if item then
			InventoryService.useItem(player, item.Id)
		end
	end
end

function InventoryService.useItem(player: Player, itemId: string): boolean
	local item = ItemDefinitions.get(itemId)
	if not item then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return false
	end

	if item.Type == "Consumable" and item.Heal then
		if humanoid.Health >= humanoid.MaxHealth then
			return false
		end
		if not InventoryService.removeItem(player, itemId, 1) then
			return false
		end
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + item.Heal)
		local root = character:FindFirstChild("HumanoidRootPart")
		if root then
			local effects = Remotes.getEvent("Effects")
			effects and effects:FireAllClients({ Type = "Sound", Name = "Cash", Position = root.Position })
		end
		return true
	elseif item.Type == "Armour" and item.Armour then
		local profile = DataServiceModule.getProfile(player)
		if profile and profile.Armour >= item.Armour then
			return false
		end
		if not InventoryService.removeItem(player, itemId, 1) then
			return false
		end
		if profile then
			profile.Armour = item.Armour
			DataServiceModule.markDirty(player)
			DataServiceModule.broadcastProfile(player)
		end
		return true
	elseif item.Type == "Ammo" and item.AmmoAmount then
		local profile = DataServiceModule.getProfile(player)
		if not profile then
			return false
		end
		if not InventoryService.removeItem(player, itemId, 1) then
			return false
		end
		if itemId == "ammo_shell" then
			profile.Ammo.Shell += item.AmmoAmount
		else
			profile.Ammo.Light += item.AmmoAmount
		end
		DataServiceModule.markDirty(player)
		DataServiceModule.broadcastProfile(player)
		return true
	end
	return false
end

-- ================================================================ lifecycle

function InventoryService.wire(dataService: any, services: {[string]: any})
	DataServiceModule = dataService
	WeaponService = services["WeaponService"]
	CombatService = services["CombatService"]
end

function InventoryService.start()
	InventoryRemote = Remotes.getEvent("Inventory") :: RemoteEvent

	InventoryRemote.OnServerEvent:Connect(function(player, action, arg)
		if type(action) ~= "string" then
			return
		end
		if action == "Equip" then
			handleEquip(player, arg)
		elseif action == "Unequip" then
			if arg == nil then
				WeaponService.unequipCurrent(player)
			elseif type(arg) == "string" then
				WeaponService.forceUnequip(player, arg)
			end
		elseif action == "Use" and type(arg) == "string" then
			InventoryService.useItem(player, arg)
		elseif action == "RequestSync" then
			InventoryService.syncInventory(player)
		end
	end)

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			task.wait(0.5)
			InventoryService.syncInventory(player)
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		WeaponService.clearPlayerAmmoState(player)
	end)
end

return InventoryService
