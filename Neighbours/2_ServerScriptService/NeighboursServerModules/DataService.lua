--!strict
-- NEIGHBOURS // DataService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Server-authoritative player data: cash, bank, inventory, vehicles, appearance, settings.
-- DataStore-backed with retries, autosave, save-on-leave and BindToClose.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Config = require(Shared:WaitForChild("Config"))
local Util = require(Shared:WaitForChild("Util"))

local DataService = {}

local STORE_NAME = "NeighboursPlayerData_v1"
local store = nil
pcall(function()
	store = DataStoreService:GetDataStore(STORE_NAME)
end)

local profiles: {[Player]: any} = {}
local dirty: {[Player]: boolean} = {}
local loadedCallbacks: {[Player]: ({any} -> ())} = {}

export type Profile = {
	Cash: number,
	Bank: number,
	Armour: number,
	Inventory: {{Id: string, Count: number}},
	Ammo: {Light: number, Shell: number},
	OwnedVehicles: {string},
	VehicleColors: {[string]: {number}},
	OwnedClothing: {string},
	Appearance: {
		Skin: number,
		Hair: string,
		HairColor: number,
		Top: string,
		Bottom: string,
		Accessories: {string},
	},
	Settings: {Sfx: boolean, Music: boolean, ShiftLock: boolean},
	Stats: {Playtime: number, Punches: number, Deliveries: number, Kills: number},
}

local function defaultProfile(): Profile
	return {
		Cash = Config.StartingCash,
		Bank = Config.StartingBank,
		Armour = 0,
		Inventory = {},
		Ammo = { Light = 0, Shell = 0 },
		OwnedVehicles = { "beater" },
		VehicleColors = {},
		OwnedClothing = { "top_blackhoodie", "bottom_jeans", "shoes_trainers" },
		Appearance = {
			Skin = 3,
			Hair = "hair_fade",
			HairColor = 1,
			Top = "top_blackhoodie",
			Bottom = "bottom_jeans",
			Accessories = {},
		},
		Settings = { Sfx = true, Music = true, ShiftLock = true },
		Stats = { Playtime = 0, Punches = 0, Deliveries = 0, Kills = 0 },
	}
end

local function sanitize(raw: any): Profile
	local profile = defaultProfile()
	if type(raw) ~= "table" then
		return profile
	end
	for key, value in pairs(raw) do
		if profile[key] ~= nil and type(value) == type(profile[key]) then
			if key == "Inventory" and type(value) == "table" then
				profile.Inventory = {}
				for _, entry in ipairs(value) do
					if type(entry) == "table" and type(entry.Id) == "string" then
						table.insert(profile.Inventory, { Id = entry.Id, Count = tonumber(entry.Count) or 1 })
					end
				end
			else
				profile[key] = value
			end
		end
	end
	profile.Cash = math.clamp(tonumber(profile.Cash) or 0, 0, Config.Economy.MaxCash)
	profile.Bank = math.clamp(tonumber(profile.Bank) or 0, 0, Config.Economy.MaxCash)
	return profile
end

local function keyForPlayer(player: Player): string
	return "player_" .. player.UserId
end

local function loadProfile(player: Player): Profile
	local profile: Profile? = nil
	if store then
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return store:GetAsync(keyForPlayer(player))
			end)
			if ok then
				profile = sanitize(result)
				break
			else
				warn("[Neighbours] DataStore load failed (attempt " .. attempt .. "): " .. tostring(result))
				task.wait(2 ^ attempt)
			end
		end
	end
	return profile or defaultProfile()
end

local function saveProfile(player: Player): boolean
	local profile = profiles[player]
	if not profile or not store then
		return false
	end
	local ok, err = pcall(function()
		store:UpdateAsync(keyForPlayer(player), function()
			return profile
		end)
	end)
	if not ok then
		warn("[Neighbours] DataStore save failed for " .. player.Name .. ": " .. tostring(err))
	end
	return ok
end

-- ========== public API ==========

function DataService.getProfile(player: Player): Profile?
	return profiles[player]
end

function DataService.waitForProfile(player: Player, timeout: number?): Profile?
	timeout = timeout or 15
	local start = os.clock()
	while os.clock() - start < timeout do
		local profile = profiles[player]
		if profile then
			return profile
		end
		task.wait(0.1)
	end
	return nil
end

function DataService.onProfileLoaded(player: Player, callback: ({any} -> ()))
	local profile = profiles[player]
	if profile then
		task.spawn(callback, profile)
	else
		loadedCallbacks[player] = callback
	end
end

function DataService.markDirty(player: Player)
	dirty[player] = true
end

function DataService.addCash(player: Player, amount: number): number
	local profile = profiles[player]
	if not profile then return 0 end
	profile.Cash = math.clamp(profile.Cash + amount, 0, Config.Economy.MaxCash)
	DataService.markDirty(player)
	DataService.broadcastProfile(player)
	return profile.Cash
end

function DataService.tryRemoveCash(player: Player, amount: number): boolean
	local profile = profiles[player]
	if not profile or profile.Cash < amount then
		return false
	end
	profile.Cash -= amount
	DataService.markDirty(player)
	DataService.broadcastProfile(player)
	return true
end

function DataService.addBank(player: Player, amount: number): number
	local profile = profiles[player]
	if not profile then return 0 end
	profile.Bank = math.clamp(profile.Bank + amount, 0, Config.Economy.MaxCash)
	DataService.markDirty(player)
	DataService.broadcastProfile(player)
	return profile.Bank
end

function DataService.broadcastProfile(player: Player)
	local profile = profiles[player]
	if not profile then return end
	local hud = ReplicatedStorage:FindFirstChild("NeighboursRemotes")
	local remote = hud and hud:FindFirstChild("HUDState")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireClient(player, "Profile", {
			Cash = profile.Cash,
			Bank = profile.Bank,
			Armour = profile.Armour,
			Ammo = profile.Ammo,
			OwnedVehicles = profile.OwnedVehicles,
			VehicleColors = profile.VehicleColors,
		})
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local cashStat = leaderstats:FindFirstChild("Cash")
		if cashStat then
			cashStat.Value = profile.Cash
		end
	end
end

function DataService.saveNow(player: Player): boolean
	dirty[player] = nil
	return saveProfile(player)
end

-- ========== lifecycle ==========

function DataService.start()
	local function onPlayerAdded(player: Player)
		local profile = loadProfile(player)
		profiles[player] = profile

		local leaderstats = Instance.new("Folder")
		leaderstats.Name = "leaderstats"
		local cashStat = Instance.new("IntValue")
		cashStat.Name = "Cash"
		cashStat.Value = profile.Cash
		cashStat.Parent = leaderstats
		leaderstats.Parent = player

		local callback = loadedCallbacks[player]
		loadedCallbacks[player] = nil
		if callback then
			task.spawn(callback, profile)
		end
		DataService.broadcastProfile(player)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayerAdded, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		saveProfile(player)
		profiles[player] = nil
		dirty[player] = nil
		loadedCallbacks[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(Config.Economy.AutosaveInterval)
			for player in pairs(dirty) do
				if profiles[player] then
					task.spawn(saveProfile, player)
					dirty[player] = nil
				end
			end
		end
	end)

	game:BindToClose(function()
		if RunService:IsStudio() then
			task.wait(1)
			return
		end
		for _, player in ipairs(Players:GetPlayers()) do
			saveProfile(player)
		end
	end)
end

return DataService
