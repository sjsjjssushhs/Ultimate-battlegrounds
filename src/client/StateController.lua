--[[
	StateController.lua
	Listens to the StateUpdate remote and routes server truth to the right
	subsystem: meter -> UI, combo -> UI, knockback -> own character physics,
	barrage -> combat controller, damage numbers -> UI + camera impulse.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("UBShared")
local Remotes = require(shared.Remotes)

local StateController = {}

local player = Players.LocalPlayer

local meter = 0
local barrageRunner = nil

function StateController.GetMeter()
	return meter
end

function StateController.SetBarrageRunner(fn)
	barrageRunner = fn
end

function StateController.Init(deps)
	local stateUpdate = Remotes.Get("StateUpdate")

	stateUpdate.OnClientEvent:Connect(function(payload)
		if typeof(payload) ~= "table" or type(payload.Type) ~= "string" then
			return
		end

		if payload.Type == "Meter" then
			meter = payload.Value or 0
			deps.UI.SetMeter(meter)
		elseif payload.Type == "Combo" then
			deps.UI.ShowCombo(payload.Count or 0)
		elseif payload.Type == "DamageDealt" then
			deps.UI.SpawnDamageNumber(payload.Position, payload.Amount or 0, payload.Crit, payload.Blocked)
			if not payload.Blocked then
				deps.Camera.Impulse(payload.Crit and 1.6 or 0.7)
			end
		elseif payload.Type == "Knockback" then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and typeof(payload.Velocity) == "Vector3" then
				root.AssemblyLinearVelocity = payload.Velocity
			end
		elseif payload.Type == "Cooldown" then
			deps.UI.SetCooldown(payload.Move, payload.Duration or 0)
		elseif payload.Type == "Leap" then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and typeof(payload.Power) == "number" then
				local look = root.CFrame.LookVector
				local forward = typeof(payload.Forward) == "number" and payload.Forward or 0
				root.AssemblyLinearVelocity = Vector3.new(look.X * forward, payload.Power, look.Z * forward)
			end
		elseif payload.Type == "Barrage" then
			if barrageRunner then
				task.spawn(barrageRunner, payload.Target, payload.Ticks, payload.Interval)
			end
		end
	end)

	local function watchCharacter(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if not humanoid then
			return
		end
		deps.UI.SetHealth(humanoid.Health / humanoid.MaxHealth)
		humanoid.HealthChanged:Connect(function(health)
			deps.UI.SetHealth(health / humanoid.MaxHealth)
			if health < humanoid.MaxHealth then
				deps.UI.FlashHurt()
			end
		end)
	end

	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

return StateController
