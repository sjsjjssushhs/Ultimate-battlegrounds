--!strict
-- NEIGHBOURS // InteractionService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Player-to-player interactions: cash transfers (with UI), cash drops on the ground,
-- emotes, and a two-sided validated trade (items + cash, both sides must ready up).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))
local WeaponDefinitions = require(Shared:WaitForChild("WeaponDefinitions"))
local ItemDefinitions = require(Shared:WaitForChild("ItemDefinitions"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))

local InteractionService = {}

local DataServiceModule: any = nil
local EconomyService: any = nil
local InventoryService: any = nil

local InteractionRemote: RemoteEvent

type TradeOffer = {
	From: Player,
	To: Player,
	FromItems: {[string]: number},
	ToItems: {[string]: number},
	FromCash: number,
	ToCash: number,
	FromReady: boolean,
	ToReady: boolean,
	Active: boolean,
}

local pendingTrades: {[Player]: TradeOffer} = {}

local function notify(player: Player, message: string, kind: string?)
	local hud = Remotes.getEvent("HUDState")
	if hud then
		hud:FireClient(player, "Notify", message, kind or "info")
	end
end

-- ================================================================ cash gives & drops

local function handleGive(player: Player, targetName: string, amount: number)
	local target = Players:FindFirstChild(targetName)
	if target and target:IsA("Player") then
		local ok, message = EconomyService.transfer(player, target, amount)
		notify(player, message, ok and "success" or "error")
	end
end

local function handleDropCash(player: Player, amount: number)
	local profile = DataServiceModule.getProfile(player)
	if not profile or type(amount) ~= "number" then
		return
	end
	amount = math.floor(amount)
	if amount <= 0 or profile.Cash < amount then
		return
	end
	local root = Util.getRoot(player)
	if not root then
		return
	end
	profile.Cash -= amount
	DataServiceModule.markDirty(player)
	DataServiceModule.broadcastProfile(player)

	local cashPile = Util.part({
		Name = "CashDrop", Size = Vector3.new(1.2, 0.4, 0.8), Color = Color3.fromRGB(90, 170, 90),
		Material = Enum.Material.SmoothPlastic, Anchored = false,
		CanCollide = false, CFrame = root.CFrame * CFrame.new(0, -2, -2), Parent = workspace,
	})
	cashPile:SetAttribute("CashAmount", amount)
	cashPile:SetAttribute("DroppedBy", player.Name)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick up " .. Util.formatMoney(amount)
	prompt.ObjectText = "Cash"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = cashPile
	prompt.Triggered:Connect(function(who)
		local pickedProfile = DataServiceModule.getProfile(who)
		if pickedProfile then
			DataServiceModule.addCash(who, amount)
			notify(who, "Picked up " .. Util.formatMoney(amount), "success")
			cashPile:Destroy()
		end
	end)

	Debris:AddItem(cashPile, 120)
end

-- ================================================================ trades

local function cancelTrade(trade: TradeOffer?, reason: string)
	if not trade or not trade.Active then
		return
	end
	trade.Active = false
	notify(trade.From, reason, "error")
	notify(trade.To, reason, "error")
	local remote = Remotes.getEvent("Interaction")
	if remote then
		remote:FireClient(trade.From, "TradeClosed")
		remote:FireClient(trade.To, "TradeClosed")
	end
	pendingTrades[trade.From] = nil
	pendingTrades[trade.To] = nil
end

local function completeTrade(trade: TradeOffer)
	local fromProfile = DataServiceModule.getProfile(trade.From)
	local toProfile = DataServiceModule.getProfile(trade.To)
	if not fromProfile or not toProfile then
		cancelTrade(trade, "Trade failed — profile not loaded")
		return
	end

	-- validate all offers still exist
	for itemId, count in pairs(trade.FromItems) do
		if InventoryService.countItem(trade.From, itemId) < count then
			cancelTrade(trade, "Trade failed — items changed")
			return
		end
	end
	for itemId, count in pairs(trade.ToItems) do
		if InventoryService.countItem(trade.To, itemId) < count then
			cancelTrade(trade, "Trade failed — items changed")
			return
		end
	end
	if fromProfile.Cash < trade.FromCash or toProfile.Cash < trade.ToCash then
		cancelTrade(trade, "Trade failed — cash changed")
		return
	end

	-- execute atomically
	for itemId, count in pairs(trade.FromItems) do
		InventoryService.removeItem(trade.From, itemId, count)
		InventoryService.addItem(trade.To, itemId, count)
	end
	for itemId, count in pairs(trade.ToItems) do
		InventoryService.removeItem(trade.To, itemId, count)
		InventoryService.addItem(trade.From, itemId, count)
	end
	if trade.FromCash > 0 then
		fromProfile.Cash -= trade.FromCash
		toProfile.Cash += trade.FromCash
	end
	if trade.ToCash > 0 then
		toProfile.Cash -= trade.ToCash
		fromProfile.Cash += trade.ToCash
	end
	DataServiceModule.markDirty(trade.From)
	DataServiceModule.markDirty(trade.To)
	DataServiceModule.broadcastProfile(trade.From)
	DataServiceModule.broadcastProfile(trade.To)

	trade.Active = false
	pendingTrades[trade.From] = nil
	pendingTrades[trade.To] = nil
	notify(trade.From, "Trade complete", "success")
	notify(trade.To, "Trade complete", "success")
	local remote = Remotes.getEvent("Interaction")
	if remote then
		remote:FireClient(trade.From, "TradeClosed")
		remote:FireClient(trade.To, "TradeClosed")
	end
end

local function handleTradeUpdate(player: Player, sideItems: any, cash: any)
	local trade = pendingTrades[player]
	if not trade or not trade.Active then
		return
	end
	if typeof(sideItems) ~= "table" or type(cash) ~= "number" then
		return
	end
	local isFrom = trade.From == player
	local items: {[string]: number} = {}
	for itemId, count in pairs(sideItems) do
		if type(itemId) == "string" and type(count) == "number" and count > 0 then
			items[itemId] = math.floor(count)
		end
	end
	cash = math.max(0, math.floor(cash))

	if isFrom then
		trade.FromItems = items
		trade.FromCash = cash
		trade.FromReady = false
	else
		trade.ToItems = items
		trade.ToCash = cash
		trade.ToReady = false
	end

	-- replicate both offers so the trade UI shows them live
	local remote = Remotes.getEvent("Interaction")
	if remote then
		local function stateFor(viewer: Player)
			return {
				FromItems = trade.FromItems, ToItems = trade.ToItems,
				FromCash = trade.FromCash, ToCash = trade.ToCash,
				FromReady = trade.FromReady, ToReady = trade.ToReady,
				YourSide = (viewer == trade.From) and "From" or "To",
			}
		end
		remote:FireClient(trade.From, "TradeState", stateFor(trade.From))
		remote:FireClient(trade.To, "TradeState", stateFor(trade.To))
	end
end

local function handleTradeReady(player: Player)
	local trade = pendingTrades[player]
	if not trade or not trade.Active then
		return
	end
	if trade.From == player then
		trade.FromReady = true
	else
		trade.ToReady = true
	end
	if trade.FromReady and trade.ToReady then
		completeTrade(trade)
	end
end

-- ================================================================ emotes (procedural)

local function playEmote(player: Player, emoteName: string)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return
	end
	if character:GetAttribute("Ragdolled") then
		return
	end

	local root = Util.getRoot(player)
	if not root then
		return
	end

	-- Procedural emotes via Motor6D C0 poses replicated from the server
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local neck = character:FindFirstChild("Neck", true)

	if emoteName == "Wave" then
		local shoulder = character:FindFirstChild("RightShoulder", true) or character:FindFirstChild("Right Shoulder", true)
		if shoulder and shoulder:IsA("Motor6D") then
			local original = shoulder.C0
			shoulder.C0 = original * CFrame.Angles(0, 0, math.rad(160))
			task.spawn(function()
				for _ = 1, 4 do
					shoulder.C0 = original * CFrame.Angles(0, 0, math.rad(150))
					task.wait(0.18)
					shoulder.C0 = original * CFrame.Angles(0, 0, math.rad(170))
					task.wait(0.18)
				end
				shoulder.C0 = original
			end)
		end
	elseif emoteName == "T-Pose" then
		for _, side in ipairs({ { "RightShoulder", "Right Shoulder", 1 }, { "LeftShoulder", "Left Shoulder", -1 } }) do
			local shoulder = character:FindFirstChild(side[1], true) or character:FindFirstChild(side[2], true)
			if shoulder and shoulder:IsA("Motor6D") then
				local original = shoulder.C0
				shoulder.C0 = original * CFrame.Angles(0, 0, math.rad(88) * side[3])
				task.delay(2.5, function()
					shoulder.C0 = original
				end)
			end
		end
	elseif emoteName == "Bow" and torso then
		local waist = character:FindFirstChild("Waist", true) or character:FindFirstChild("RootJoint", true)
		if waist and waist:IsA("Motor6D") then
			local original = waist.C0
			waist.C0 = original * CFrame.Angles(math.rad(40), 0, 0)
			task.delay(1.2, function()
				waist.C0 = original
			end)
		end
	elseif emoteName == "Sit" and character:FindFirstChildOfClass("Humanoid") then
		humanoid.Sit = true
	end
end

-- ================================================================ lifecycle

function InteractionService.wire(dataService: any, services: {[string]: any})
	DataServiceModule = dataService
	EconomyService = services["EconomyService"]
	InventoryService = services["InventoryService"]
end

function InteractionService.start()
	InteractionRemote = Remotes.getEvent("Interaction") :: RemoteEvent

	InteractionRemote.OnServerEvent:Connect(function(player, action, a, b, c)
		if type(action) ~= "string" then
			return
		end

		if action == "Give" and type(a) == "string" and type(b) == "number" then
			handleGive(player, a, b)
		elseif action == "DropCash" and type(a) == "number" then
			handleDropCash(player, a)
		elseif action == "Emote" and type(a) == "string" then
			playEmote(player, a)
		elseif action == "TradeRequest" and type(a) == "string" then
			local target = Players:FindFirstChild(a)
			if target and target:IsA("Player") and target ~= player then
				if pendingTrades[player] or pendingTrades[target] then
					notify(player, "One of you is already trading", "error")
					return
				end
				local trade: TradeOffer = {
					From = player, To = target,
					FromItems = {}, ToItems = {}, FromCash = 0, ToCash = 0,
					FromReady = false, ToReady = false, Active = true,
				}
				pendingTrades[player] = trade
				pendingTrades[target] = trade
				InteractionRemote:FireClient(target, "TradeRequest", player.Name)
				notify(player, "Trade request sent to " .. target.Name, "info")
			end
		elseif action == "TradeAccept" then
			local trade = pendingTrades[player]
			if trade and trade.Active and trade.To == player then
				InteractionRemote:FireClient(trade.From, "TradeOpened", trade.To.Name)
				InteractionRemote:FireClient(trade.To, "TradeOpened", trade.From.Name)
			end
		elseif action == "TradeDecline" then
			local trade = pendingTrades[player]
			if trade then
				cancelTrade(trade, "Trade declined")
			end
		elseif action == "TradeUpdate" then
			handleTradeUpdate(player, a, b)
		elseif action == "TradeReady" then
			handleTradeReady(player)
		elseif action == "TradeCancel" then
			local trade = pendingTrades[player]
			if trade then
				cancelTrade(trade, "Trade cancelled")
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		local trade = pendingTrades[player]
		if trade then
			cancelTrade(trade, "Trade cancelled — player left")
		end
	end)
end

return InteractionService
