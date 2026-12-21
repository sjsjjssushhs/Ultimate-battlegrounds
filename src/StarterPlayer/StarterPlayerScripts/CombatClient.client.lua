local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CombatConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local requestRemote = remotes:WaitForChild("CombatRequest")
local stateRemote = remotes:WaitForChild("CombatState")
local effectRemote = remotes:WaitForChild("CombatEffect")

local combatFolder = script.Parent:WaitForChild("Combat")
local proceduralAnimator = require(combatFolder:WaitForChild("ProceduralAnimator"))
local combatEffects = require(combatFolder:WaitForChild("CombatEffects"))

local localPlayer = Players.LocalPlayer
local effects = combatEffects.create()
local animators = {}
local latestStates = {}

local keyCodes = {
	["1"] = Enum.KeyCode.One,
	["2"] = Enum.KeyCode.Two,
	["3"] = Enum.KeyCode.Three,
	["4"] = Enum.KeyCode.Four,
}
local abilitiesByKey = {}
for abilityName, ability in pairs(config.Abilities) do
	abilitiesByKey[keyCodes[ability.Key]] = abilityName
end

local function canSend()
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid and humanoid.Health > 0
end

local function send(action, extra)
	if not canSend() then
		return
	end
	local payload = { Action = action }
	for key, value in pairs(extra or {}) do
		payload[key] = value
	end
	requestRemote:FireServer(payload)
end

local function getDashDirection()
	if UserInputService:IsKeyDown(Enum.KeyCode.W) then
		return "Forward"
	elseif UserInputService:IsKeyDown(Enum.KeyCode.S) then
		return "Backward"
	elseif UserInputService:IsKeyDown(Enum.KeyCode.A) then
		return "Left"
	elseif UserInputService:IsKeyDown(Enum.KeyCode.D) then
		return "Right"
	end
	return "Forward"
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or UserInputService:GetFocusedTextBox() or not canSend() then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		send("Punch")
	elseif input.KeyCode == Enum.KeyCode.F then
		send("Block", { Active = true })
	elseif input.KeyCode == Enum.KeyCode.Q then
		send("Dash", { Direction = getDashDirection() })
	elseif abilitiesByKey[input.KeyCode] then
		send(abilitiesByKey[input.KeyCode])
	end
end)

UserInputService.InputEnded:Connect(function(input, gameProcessed)
	if not gameProcessed and not UserInputService:GetFocusedTextBox() and input.KeyCode == Enum.KeyCode.F then
		send("Block", { Active = false })
	end
end)

local function applyState(player, state)
	latestStates[player] = state
	local character = player.Character
	local animator = character and animators[character]
	if animator then
		animator.Play(state.Animation, state.AnimationDuration, state.AnimationSerial)
	end
end

stateRemote.OnClientEvent:Connect(function(data)
	if typeof(data) ~= "table"
		or typeof(data.Player) ~= "Instance"
		or not data.Player:IsA("Player")
		or typeof(data.State) ~= "table" then
		return
	end
	applyState(data.Player, data.State)
end)

effectRemote.OnClientEvent:Connect(function(data)
	effects.Play(data)
end)

local function setupCharacter(character)
	if animators[character] then
		return
	end
	task.spawn(function()
		character:WaitForChild("Humanoid")
		character:WaitForChild("HumanoidRootPart")
		if not character.Parent then
			return
		end
		local animator = proceduralAnimator.create(character)
		animators[character] = animator
		local player = Players:GetPlayerFromCharacter(character)
		local latestState = player and latestStates[player]
		if latestState then
			animator.Play(latestState.Animation, latestState.AnimationDuration, latestState.AnimationSerial)
		end
		character.AncestryChanged:Connect(function(_, parent)
			if parent == nil then
				animator.Destroy()
				animators[character] = nil
			end
		end)
	end)
end

local function registerPlayer(player)
	player.CharacterAdded:Connect(setupCharacter)
	if player.Character then
		setupCharacter(player.Character)
	end
end

Players.PlayerAdded:Connect(registerPlayer)
Players.PlayerRemoving:Connect(function(player)
	latestStates[player] = nil
end)

for _, player in ipairs(Players:GetPlayers()) do
	registerPlayer(player)
end
