--!strict
-- NEIGHBOURS // EconomyService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Server-authoritative cash and banking: deposits, withdrawals, player-to-player transfers,
-- ATM prompts, and a query function the banking UI uses.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))

local EconomyService = {}

local DataServiceModule: any = nil

local EconomyRemote: RemoteEvent
local EconomyQuery: RemoteFunction
local EffectsRemote: RemoteEvent

function EconomyService.playCashSound(player: Player)
	local root = Util.getRoot(player)
	if root and EffectsRemote then
		EffectsRemote:FireAllClients({ Type = "Sound", Name = "Cash", Position = root.Position })
	end
end

-- ================================================================ ATM wiring

function EconomyService.registerAtm(part: BasePart)
	if part:FindFirstChild("NeighboursATMPrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "NeighboursATMPrompt"
	prompt.ActionText = "Bank"
	prompt.ObjectText = "ATM"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 8
	prompt.HoldDuration = 0.15
	prompt.Parent = part
	prompt.Triggered:Connect(function(player)
		local remote = Remotes.getEvent("HUDState")
		if remote then
			remote:FireClient(player, "OpenBanking")
		end
	end)
end

-- ================================================================ actions

local function notify(player: Player, message: string, kind: string?)
	local remote = Remotes.getEvent("HUDState")
	if remote then
		remote:FireClient(player, "Notify", message, kind or "info")
	end
end

local function handleDeposit(player: Player, amount: any): (boolean, string)
	if type(amount) ~= "number" or amount ~= amount or amount <= 0 then
		return false, "Enter a valid amount"
	end
	amount = math.floor(amount)
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return false, "Loading…"
	end
	if profile.Cash < amount then
		return false, "Not enough cash on you"
	end
	profile.Cash -= amount
	profile.Bank += amount
	DataServiceModule.markDirty(player)
	DataServiceModule.broadcastProfile(player)
	EconomyService.playCashSound(player)
	return true, Util.formatMoney(amount) .. " deposited"
end

local function handleWithdraw(player: Player, amount: any): (boolean, string)
	if type(amount) ~= "number" or amount ~= amount or amount <= 0 then
		return false, "Enter a valid amount"
	end
	amount = math.floor(amount)
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return false, "Loading…"
	end
	if profile.Bank < amount then
		return false, "Not enough in the bank"
	end
	profile.Bank -= amount
	profile.Cash += amount
	DataServiceModule.markDirty(player)
	DataServiceModule.broadcastProfile(player)
	EconomyService.playCashSound(player)
	return true, Util.formatMoney(amount) .. " withdrawn"
end

function EconomyService.transfer(fromPlayer: Player, toPlayer: Player, amount: number): (boolean, string)
	if fromPlayer == toPlayer then
		return false, "You can't pay yourself"
	end
	if type(amount) ~= "number" or amount ~= amount or amount <= 0 then
		return false, "Enter a valid amount"
	end
	amount = math.floor(amount)
	local profile = DataServiceModule.getProfile(fromPlayer)
	local targetProfile = DataServiceModule.getProfile(toPlayer)
	if not profile or not targetProfile then
		return false, "Not loaded yet"
	end
	if profile.Cash < amount then
		return false, "Not enough cash on you"
	end
	profile.Cash -= amount
	targetProfile.Cash = math.clamp(targetProfile.Cash + amount, 0, Config.Economy.MaxCash)
	DataServiceModule.markDirty(fromPlayer)
	DataServiceModule.markDirty(toPlayer)
	DataServiceModule.broadcastProfile(fromPlayer)
	DataServiceModule.broadcastProfile(toPlayer)

	local root = Util.getRoot(toPlayer)
	if root and EffectsRemote then
		EffectsRemote:FireAllClients({ Type = "CashPopup", Position = root.Position + Vector3.new(0, 2, 0), Amount = amount })
	end
	EconomyService.playCashSound(fromPlayer)
	return true, "Paid " .. toPlayer.Name .. " " .. Util.formatMoney(amount)
end

-- ================================================================ lifecycle

function EconomyService.wire(dataService: any, _services: {[string]: any})
	DataServiceModule = dataService
end

function EconomyService.start()
	EconomyRemote = Remotes.getEvent("Economy") :: RemoteEvent
	EconomyQuery = Remotes.getFunction("EconomyQuery") :: RemoteFunction
	EffectsRemote = Remotes.getEvent("Effects") :: RemoteEvent

	EconomyRemote.OnServerEvent:Connect(function(player, action, targetName, amount)
		if action == "Transfer" and type(targetName) == "string" and type(amount) == "number" then
			local target = Players:FindFirstChild(targetName)
			if target and target:IsA("Player") then
				local ok, message = EconomyService.transfer(player, target, amount)
				notify(player, message, ok and "success" or "error")
			else
				notify(player, "Player not found", "error")
			end
		end
	end)

	EconomyQuery.OnServerInvoke = function(player, action, amount)
		if action == "Deposit" then
			return handleDeposit(player, amount)
		elseif action == "Withdraw" then
			return handleWithdraw(player, amount)
		elseif action == "Balances" then
			local profile = DataServiceModule.getProfile(player)
			if profile then
				return true, { Cash = profile.Cash, Bank = profile.Bank }
			end
			return false, "Loading…"
		end
		return false, "Unknown action"
	end
end

return EconomyService
