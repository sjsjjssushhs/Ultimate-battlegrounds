--[[
	CombatService.lua
	Authoritative combat brain. NEVER trusts the client:
	  * rate-limits every request
	  * owns all cooldowns, combo windows, stun and block state
	  * runs hitboxes server-side and resolves damage itself
	  * replication of feel (knockback, barrage teleports) goes through
	    StateUpdate to the owning client, which owns its character physics
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("UBShared")
local GameConfig = require(shared.GameConfig)
local Moves = require(shared.Moves)
local Hitbox = require(shared.Hitbox)
local Remotes = require(shared.Remotes)

local CombatService = {}

local combatRequest
local stateUpdate
local vfxRemote

local PlayerData = {}
local BarrageState = {}

local function newData()
	return {
		Meter = 0,
		Combo = 0,
		ComboExpire = 0,
		LastRequest = 0,
		LastM1 = 0,
		Cooldowns = {},
		Blocking = false,
		LastAttacker = nil,
		UltimateActive = false,
	}
end

function CombatService.GetPlayerData(player)
	return PlayerData[player]
end

function CombatService.SendState(player, payload)
	stateUpdate:FireClient(player, payload)
end

function CombatService.BroadcastVFX(kind, payload)
	vfxRemote:FireAllClients(kind, payload)
end

function CombatService.SetMeter(player, value)
	local data = PlayerData[player]
	if not data then
		return
	end
	data.Meter = math.clamp(value, 0, GameConfig.Meter.Max)
	player:SetAttribute("UltimateMeter", data.Meter)
	CombatService.SendState(player, { Type = "Meter", Value = data.Meter })
end

function CombatService.AddMeter(player, amount)
	local data = PlayerData[player]
	if not data then
		return
	end
	CombatService.SetMeter(player, data.Meter + amount)
end

local function isPlayerCharacter(model)
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character == model then
			return player
		end
	end
	return nil
end

local function applyKnockback(victimModel, velocity)
	local victimPlayer = isPlayerCharacter(victimModel)
	if victimPlayer then
		CombatService.SendState(victimPlayer, { Type = "Knockback", Velocity = velocity })
	else
		local root = victimModel:FindFirstChild("HumanoidRootPart")
		if root then
			root.AssemblyLinearVelocity = velocity
		end
	end
end

local function setStunned(victimModel, duration)
	victimModel:SetAttribute("Stunned", true)
	task.delay(duration, function()
		if victimModel.Parent and victimModel:GetAttribute("Stunned") then
			victimModel:SetAttribute("Stunned", false)
		end
	end)
end

local function setRagdolled(victimModel, duration)
	victimModel:SetAttribute("Ragdolled", true)
	task.delay(duration, function()
		if victimModel.Parent then
			victimModel:SetAttribute("Ragdolled", false)
		end
	end)
end

function CombatService.DealDamage(attackerPlayer, victimModel, damage, opts)
	opts = opts or {}
	local victimHumanoid = victimModel:FindFirstChildOfClass("Humanoid")
	if not victimHumanoid or victimHumanoid.Health <= 0 then
		return false
	end

	local victimPlayer = isPlayerCharacter(victimModel)
	local victimData = victimPlayer and PlayerData[victimPlayer]

	local finalDamage = damage
	local blocked = false

	if victimData and victimData.Blocking and not opts.BreakBlock then
		blocked = true
		finalDamage = damage * GameConfig.Combat.BlockMultiplier
	elseif victimData and victimData.Blocking and opts.BreakBlock then
		victimData.Blocking = false
		victimModel:SetAttribute("Blocking", false)
		setStunned(victimModel, GameConfig.Combat.BlockBreakStun)
		CombatService.BroadcastVFX("GuardBreak", { Position = victimHumanoid.RootPart and victimHumanoid.RootPart.Position })
	end

	victimHumanoid:TakeDamage(finalDamage)

	if victimPlayer then
		CombatService.AddMeter(victimPlayer, finalDamage * GameConfig.Meter.OnTake)
	end

	local attackerData = attackerPlayer and PlayerData[attackerPlayer]
	if attackerData then
		local bonus = (blocked and 0 or 1) * (GameConfig.Meter.OnDeal + (attackerData.Combo * GameConfig.Meter.ComboBonus))
		CombatService.AddMeter(attackerPlayer, finalDamage * bonus)
		attackerData.LastAttacker = victimModel
		if not blocked then
			attackerData.Combo += 1
			attackerData.ComboExpire = os.clock() + GameConfig.Combat.M1ComboReset
			CombatService.SendState(attackerPlayer, { Type = "Combo", Count = attackerData.Combo })
		end
		local root = victimHumanoid.RootPart
		CombatService.SendState(attackerPlayer, {
			Type = "DamageDealt",
			Position = root and root.Position,
			Amount = math.floor(finalDamage + 0.5),
			Crit = opts.Crit == true,
			Blocked = blocked,
		})
	end

	if not blocked then
		if opts.Knockback then
			applyKnockback(victimModel, opts.Knockback)
		end
		if opts.Stun then
			setStunned(victimModel, opts.Stun)
		end
		if opts.RagdollTime then
			setRagdolled(victimModel, opts.RagdollTime)
		end
		local root = victimHumanoid.RootPart
		if root then
			CombatService.BroadcastVFX("HitSpark", {
				Position = root.Position,
				Crit = opts.Crit == true,
			})
		end
	end

	return true
end

local function directionTo(fromRoot, victimRoot)
	local delta = victimRoot.Position - fromRoot.Position
	local flat = Vector3.new(delta.X, 0, delta.Z)
	if flat.Magnitude < 0.05 then
		return fromRoot.CFrame.LookVector
	end
	return flat.Unit
end

--------------------------------------------------------------------
-- M1 combo
--------------------------------------------------------------------

local function handleM1(player, data, request)
	local pData = PlayerData[player]
	local now = os.clock()
	if now - pData.LastM1 > GameConfig.Combat.M1ComboReset then
		pData.Combo = 0
	end

	local comboIndex = math.clamp(tonumber(request.ComboIndex) or 1, 1, 4)
	if comboIndex ~= pData.Combo + 1 then
		comboIndex = 1
		pData.Combo = 0
	end
	if now - pData.LastM1 < 0.22 then
		return
	end

	pData.Combo = comboIndex
	pData.LastM1 = now

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) or humanoid.Health <= 0 then
		return
	end

	local windup = GameConfig.Combat.M1Windup[comboIndex]
	task.delay(windup, function()
		if not root.Parent or humanoid.Health <= 0 then
			return
		end
		local box = Hitbox.new({
			Character = character,
			Size = Vector3.new(7, 7, GameConfig.Combat.M1Range + 4),
			Offset = CFrame.new(0, 0, -(GameConfig.Combat.M1Range / 2 + 1)),
			Duration = 0.12,
		})
		box.OnHit:Connect(function(victim, victimHumanoid, victimRoot)
			local dir = directionTo(root, victimRoot)
			local opts = {
				Knockback = dir * GameConfig.Combat.KnockbackPower + Vector3.new(0, 8, 0),
				Stun = GameConfig.Combat.HitStun,
			}
			if comboIndex == 4 then
				if request.Launch then
					opts.Knockback = Vector3.new(dir.X * 25, GameConfig.Combat.FinisherLauncherUp, dir.Z * 25)
					opts.RagdollTime = 1.2
					CombatService.BroadcastVFX("Shockwave", { Position = victimRoot.Position, Size = 14, Color = GameConfig.Colors.Primary })
				elseif request.Slam then
					opts.Knockback = Vector3.new(0, -GameConfig.Combat.FinisherSlamDown, 0)
					opts.RagdollTime = 1.2
					CombatService.BroadcastVFX("Shockwave", { Position = victimRoot.Position, Size = 14, Color = GameConfig.Colors.Primary })
				else
					opts.Knockback = dir * 70 + Vector3.new(0, 18, 0)
					opts.RagdollTime = 0.9
				end
				opts.Crit = true
			end
			CombatService.DealDamage(player, victim, GameConfig.Combat.M1Damage[comboIndex], opts)
		end)
		box:Start()
		box:Destroy()
	end)
end

--------------------------------------------------------------------
-- M2 heavy (block breaker)
--------------------------------------------------------------------

local function handleM2(player)
	local pData = PlayerData[player]
	local now = os.clock()
	if now - (pData.Cooldowns.M2 or 0) < GameConfig.Combat.M2Cooldown then
		return
	end
	pData.Cooldowns.M2 = now

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) or humanoid.Health <= 0 then
		return
	end

	task.delay(GameConfig.Combat.M2Windup, function()
		if not root.Parent or humanoid.Health <= 0 then
			return
		end
		local box = Hitbox.new({
			Character = character,
			Size = Vector3.new(9, 9, GameConfig.Combat.M2Range + 5),
			Offset = CFrame.new(0, 0, -(GameConfig.Combat.M2Range / 2 + 1)),
			Duration = 0.15,
		})
		box.OnHit:Connect(function(victim, _, victimRoot)
			local dir = directionTo(root, victimRoot)
			CombatService.DealDamage(player, victim, GameConfig.Combat.M2Damage, {
				Knockback = dir * 80 + Vector3.new(0, 30, 0),
				Stun = GameConfig.Combat.M2Stun,
				BreakBlock = true,
				Crit = true,
			})
			CombatService.BroadcastVFX("Shockwave", { Position = victimRoot.Position, Size = 10, Color = GameConfig.Colors.Secondary })
		end)
		box:Start()
		box:Destroy()
	end)
end

--------------------------------------------------------------------
-- Moves
--------------------------------------------------------------------

local function moveOnCooldown(player, id)
	local pData = PlayerData[player]
	local now = os.clock()
	local cd = Moves[id].Cooldown
	if now - (pData.Cooldowns[id] or 0) < cd then
		return true
	end
	pData.Cooldowns[id] = now
	CombatService.SendState(player, { Type = "Cooldown", Move = id, Duration = cd })
	return false
end

local function handleMove1(player)
	if moveOnCooldown(player, "Move1") then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	task.delay(Moves.Move1.Windup, function()
		if not root.Parent then
			return
		end
		CombatService.BroadcastVFX("Slash", {
			CFrame = root.CFrame * CFrame.new(0, 0, -Moves.Move1.Range / 2) * CFrame.Angles(0, 0, math.rad(45)),
			Size = Vector3.new(14, 1.2, 14),
			Color = Moves.Move1.Color,
		})
		local box = Hitbox.new({
			Character = character,
			Size = Moves.Move1.HitboxSize,
			Offset = Moves.Move1.HitboxOffset,
			Duration = 0.18,
		})
		box.OnHit:Connect(function(victim, _, victimRoot)
			local dir = directionTo(root, victimRoot)
			CombatService.DealDamage(player, victim, Moves.Move1.Damage, {
				Knockback = dir * Moves.Move1.Knockback + Vector3.new(0, 25, 0),
				Stun = Moves.Move1.Stun,
				RagdollTime = 1.1,
				Crit = true,
			})
			CombatService.BroadcastVFX("Shockwave", { Position = victimRoot.Position, Size = 16, Color = Moves.Move1.Color })
		end)
		box:Start()
		box:Destroy()
	end)
end

local function handleMove2(player)
	if moveOnCooldown(player, "Move2") then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) then
		return
	end
	CombatService.SendState(player, { Type = "Leap", Power = 75, Forward = 28 })
	task.delay(Moves.Move2.Windup, function()
		if not root.Parent or humanoid.Health <= 0 then
			return
		end
		local origin = root.Position
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.FilterDescendantsInstances = { character }
		local ray = workspace:Raycast(origin, Vector3.new(0, -80, 0), rayParams)
		local impact = ray and ray.Position or (origin - Vector3.new(0, 40, 0))

		CombatService.BroadcastVFX("Crater", { Position = impact + Vector3.new(0, 0.5, 0), Radius = Moves.Move2.Radius, Color = Moves.Move2.Color })
		CombatService.BroadcastVFX("Shockwave", { Position = impact, Size = Moves.Move2.Radius * 2.2, Color = Moves.Move2.Color })

		local parts = Hitbox.SphereQuery(impact, Moves.Move2.Radius, { character })
		local damaged = {}
		for _, part in ipairs(parts) do
			local model = part:FindFirstAncestorOfClass("Model")
			if model and not damaged[model] and model ~= character then
				damaged[model] = true
				local victimHumanoid = model:FindFirstChildOfClass("Humanoid")
				if victimHumanoid and victimHumanoid.Health > 0 then
					local victimRoot = model:FindFirstChild("HumanoidRootPart")
					local dir = victimRoot and directionTo(root, victimRoot) or Vector3.new(0, 0, 0)
					CombatService.DealDamage(player, model, Moves.Move2.Damage, {
						Knockback = Vector3.new(dir.X * Moves.Move2.Knockback, Moves.Move2.UpKnockback, dir.Z * Moves.Move2.Knockback),
						Stun = Moves.Move2.Stun,
						RagdollTime = 1.4,
						Crit = true,
					})
				end
			end
		end
	end)
end

local function handleMove3(player)
	if moveOnCooldown(player, "Move3") then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	local best, bestDist = nil, Moves.Move3.TargetRange
	for _, victim in ipairs(workspace:GetChildren()) do
		if victim:IsA("Model") and victim ~= character then
			local victimHumanoid = victim:FindFirstChildOfClass("Humanoid")
			local victimRoot = victim:FindFirstChild("HumanoidRootPart")
			if victimHumanoid and victimHumanoid.Health > 0 and victimRoot then
				local dist = (victimRoot.Position - root.Position).Magnitude
				if dist < bestDist then
					best, bestDist = victim, dist
				end
			end
		end
	end
	if not best then
		local pData = PlayerData[player]
		pData.Cooldowns.Move3 = 0
		return
	end

	BarrageState[player] = { Target = best, TicksLeft = Moves.Move3.Ticks, FinalPending = true, LastTick = 0, Started = os.clock() }
	CombatService.SendState(player, { Type = "Barrage", Target = best, Ticks = Moves.Move3.Ticks, Interval = Moves.Move3.TickInterval })
end

local function handleBarrageTick(player, request)
	local state = BarrageState[player]
	if not state then
		return
	end
	if os.clock() - state.Started > 12 then
		BarrageState[player] = nil
		return
	end
	local target = state.Target
	local victimHumanoid = target and target:FindFirstChildOfClass("Humanoid")
	local victimRoot = target and target:FindFirstChild("HumanoidRootPart")
	local character = player.Character
	if not (victimHumanoid and victimHumanoid.Health > 0 and victimRoot and character) then
		BarrageState[player] = nil
		return
	end

	local now = os.clock()
	if now - state.LastTick < Moves.Move3.TickInterval * 0.5 then
		return
	end
	state.LastTick = now

	if request.Final and state.FinalPending then
		state.FinalPending = false
		BarrageState[player] = nil
		CombatService.DealDamage(player, target, Moves.Move3.FinalDamage, {
			Knockback = (victimRoot.Position - character.HumanoidRootPart.Position).Unit * Moves.Move3.FinalKnockback + Vector3.new(0, 40, 0),
			Stun = 1.4,
			RagdollTime = 1.3,
			Crit = true,
		})
		CombatService.BroadcastVFX("Shockwave", { Position = victimRoot.Position, Size = 22, Color = Moves.Move3.Color })
	else
		if state.TicksLeft <= 0 then
			return
		end
		state.TicksLeft -= 1
		CombatService.DealDamage(player, target, Moves.Move3.TickDamage, {
			Stun = 0.35,
		})
		CombatService.BroadcastVFX("Slash", {
			CFrame = CFrame.new(victimRoot.Position) * CFrame.Angles(math.rad(math.random(-70, 70)), math.rad(math.random(-90, 90)), math.rad(math.random(-70, 70))),
			Size = Vector3.new(8, 0.8, 8),
			Color = Moves.Move3.Color,
		})
	end
end

local function handleMove4(player, request)
	if moveOnCooldown(player, "Move4") then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) then
		return
	end

	local dir = request.Direction
	if typeof(dir) ~= "Vector3" or dir.Magnitude < 0.1 then
		dir = root.CFrame.LookVector
	end
	dir = dir.Unit

	task.delay(Moves.Move4.Windup, function()
		if not root.Parent or humanoid.Health <= 0 then
			return
		end
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.FilterDescendantsInstances = { character }

		local origin = root.Position + dir * 3
		local ray = workspace:Raycast(origin, dir * Moves.Move4.BeamLength, rayParams)
		local endpoint = ray and ray.Position or (origin + dir * Moves.Move4.BeamLength)

		CombatService.BroadcastVFX("Beam", {
			Start = origin,
			Finish = endpoint,
			Color = Moves.Move4.Color,
			Radius = 2.4,
		})

		local parts = Hitbox.SphereQuery(endpoint, Moves.Move4.ImpactRadius, { character })
		local damaged = {}
		for _, part in ipairs(parts) do
			local model = part:FindFirstAncestorOfClass("Model")
			if model and not damaged[model] and model ~= character then
				damaged[model] = true
				if model:FindFirstChildOfClass("Humanoid") then
					local victimRoot = model:FindFirstChild("HumanoidRootPart")
					local away = victimRoot and directionTo(root, victimRoot) or dir
					CombatService.DealDamage(player, model, Moves.Move4.Damage, {
						Knockback = away * Moves.Move4.Knockback + Vector3.new(0, 20, 0),
						Stun = 1.2,
						RagdollTime = 1.1,
						Crit = true,
					})
				end
			end
		end
	end)
end

--------------------------------------------------------------------
-- Training dummies (let players charge their ultimate solo)
--------------------------------------------------------------------

local DUMMY_OFFSETS = {
	Vector3.new(7, 3.5, -10),
	Vector3.new(-7, 3.5, -10),
	Vector3.new(0, 3.5, -16),
	Vector3.new(13, 3.5, -16),
}

local function makeJoint(name, part0, part1, c0, c1)
	local motor = Instance.new("Motor6D")
	motor.Name = name
	motor.Part0 = part0
	motor.Part1 = part1
	motor.C0 = c0
	motor.C1 = c1
	motor.Parent = part0
	return motor
end

local function buildDummy(position)
	local model = Instance.new("Model")
	model.Name = "TrainingDummy"

	local rootPart = Instance.new("Part")
	rootPart.Name = "HumanoidRootPart"
	rootPart.Size = Vector3.new(2, 2, 1)
	rootPart.Transparency = 1
	rootPart.CanCollide = false
	rootPart.CFrame = CFrame.new(position)

	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(2, 2, 1)
	torso.Color = Color3.fromRGB(130, 130, 145)
	torso.Material = Enum.Material.SmoothPlastic

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Shape = Enum.PartType.Ball
	head.Size = Vector3.new(1.4, 1.4, 1.4)
	head.Color = Color3.fromRGB(235, 200, 160)

	local function limb(name, offsetX, offsetY, size)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Color = Color3.fromRGB(90, 90, 105)
		part.CanCollide = false
		part.CFrame = rootPart.CFrame * CFrame.new(offsetX, offsetY, 0)
		part.Parent = model
		return part
	end

	limb("Left Arm", -1.5, 0, Vector3.new(1, 2, 1))
	limb("Right Arm", 1.5, 0, Vector3.new(1, 2, 1))
	limb("Left Leg", -0.5, -2, Vector3.new(1, 2, 1))
	limb("Right Leg", 0.5, -2, Vector3.new(1, 2, 1))

	torso.CFrame = rootPart.CFrame
	head.CFrame = rootPart.CFrame * CFrame.new(0, 1.5, 0)
	torso.Parent = model
	head.Parent = model
	rootPart.Parent = model

	local rad = math.pi / 2
	makeJoint("RootJoint", rootPart, torso, CFrame.Angles(-rad, 0, rad), CFrame.Angles(-rad, 0, rad))
	makeJoint("Neck", torso, head, CFrame.new(0, 1, 0) * CFrame.Angles(-rad, 0, math.pi), CFrame.new(0, -0.5, 0) * CFrame.Angles(-rad, 0, math.pi))
	makeJoint("Right Shoulder", torso, model:FindFirstChild("Right Arm"),
		CFrame.new(1, 0.5, 0) * CFrame.Angles(0, rad, 0), CFrame.new(-0.5, 0.5, 0) * CFrame.Angles(0, rad, 0))
	makeJoint("Left Shoulder", torso, model:FindFirstChild("Left Arm"),
		CFrame.new(-1, 0.5, 0) * CFrame.Angles(0, -rad, 0), CFrame.new(0.5, 0.5, 0) * CFrame.Angles(0, -rad, 0))
	makeJoint("Right Hip", torso, model:FindFirstChild("Right Leg"),
		CFrame.new(1, -1, 0) * CFrame.Angles(0, rad, 0), CFrame.new(0.5, 1, 0) * CFrame.Angles(0, rad, 0))
	makeJoint("Left Hip", torso, model:FindFirstChild("Left Leg"),
		CFrame.new(-1, -1, 0) * CFrame.Angles(0, -rad, 0), CFrame.new(-0.5, 1, 0) * CFrame.Angles(0, -rad, 0))

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = 250
	humanoid.Health = 250
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
	humanoid.Parent = model

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(120, 26)
	billboard.StudsOffset = Vector3.new(0, 2.4, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = head
	billboard.Parent = head
	local tag = Instance.new("TextLabel")
	tag.Size = UDim2.fromScale(1, 1)
	tag.BackgroundTransparency = 1
	tag.Font = Enum.Font.GothamBold
	tag.Text = "TRAINING DUMMY"
	tag.TextSize = 13
	tag.TextColor3 = Color3.fromRGB(255, 200, 120)
	tag.TextStrokeTransparency = 0.4
	tag.Parent = billboard

	model.PrimaryPart = rootPart
	model.Parent = workspace

	humanoid.Died:Connect(function()
		task.wait(2.5)
		if model.Parent then
			model:Destroy()
		end
		task.wait(1)
		buildDummy(position)
	end)

	return model
end

local function spawnTrainingDummies()
	local spawnAnchor = workspace:FindFirstChild("SpawnLocation")
		 or workspace:FindFirstChild("Baseplate")
	local origin = spawnAnchor and spawnAnchor.Position or Vector3.zero
	for _, offset in ipairs(DUMMY_OFFSETS) do
		buildDummy(origin + offset)
	end
end

--------------------------------------------------------------------
-- Request router
--------------------------------------------------------------------

local function onCombatRequest(player, request)
	if typeof(request) ~= "table" or type(request.Action) ~= "string" then
		return
	end

	local pData = PlayerData[player]
	if not pData then
		return
	end

	local now = os.clock()
	if now - pData.LastRequest < 0.03 then
		return
	end
	pData.LastRequest = now

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	if character:GetAttribute("Stunned") or character:GetAttribute("Ragdolled") then
		return
	end

	local action = request.Action
	if action == "M1" then
		handleM1(player, pData, request)
	elseif action == "M2" then
		handleM2(player)
	elseif action == "Block" then
		pData.Blocking = request.Enabled == true
		character:SetAttribute("Blocking", pData.Blocking)
	elseif action == "Move1" then
		handleMove1(player)
	elseif action == "Move2" then
		handleMove2(player)
	elseif action == "Move3" then
		handleMove3(player)
	elseif action == "BarrageTick" then
		handleBarrageTick(player, request)
	elseif action == "Move4" then
		handleMove4(player, request)
	end
end

--------------------------------------------------------------------
-- Lifecycle
--------------------------------------------------------------------

local function onCharacterAdded(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	local pData = PlayerData[player]
	pData.Blocking = false
	pData.Combo = 0
	character:SetAttribute("Blocking", false)
	humanoid.WalkSpeed = GameConfig.Combat.BaseWalkSpeed

	humanoid.Died:Connect(function()
		CombatService.BroadcastVFX("Death", { Position = character:GetPivot().Position })
		if pData.LastAttacker and pData.LastAttacker.Parent then
			local killer = isPlayerCharacter(pData.LastAttacker)
			if killer then
				CombatService.AddMeter(killer, 10)
				local stats = killer:FindFirstChild("leaderstats")
				local kos = stats and stats:FindFirstChild("KOs")
				if kos then
					kos.Value += 1
				end
			end
		end
		pData.LastAttacker = nil
	end)
end

function CombatService.Init()
	combatRequest = Remotes.Get("CombatRequest")
	stateUpdate = Remotes.Get("StateUpdate")
	vfxRemote = Remotes.Get("VFX")

	combatRequest.OnServerEvent:Connect(onCombatRequest)

	Players.PlayerAdded:Connect(function(player)
		PlayerData[player] = newData()
		player:SetAttribute("UltimateMeter", 0)

		local stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		local kos = Instance.new("IntValue")
		kos.Name = "KOs"
		kos.Value = 0
		kos.Parent = stats
		stats.Parent = player

		player.CharacterAdded:Connect(function(character)
			onCharacterAdded(player, character)
		end)
		if player.Character then
			onCharacterAdded(player, player.Character)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		PlayerData[player] = nil
		BarrageState[player] = nil
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		if not PlayerData[player] then
			PlayerData[player] = newData()
			player.CharacterAdded:Connect(function(character)
				onCharacterAdded(player, character)
			end)
		end
	end

	spawnTrainingDummies()
end

return CombatService
