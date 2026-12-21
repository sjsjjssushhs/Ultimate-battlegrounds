local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CombatConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local requestRemote = remotes:WaitForChild("CombatRequest")
local stateRemote = remotes:WaitForChild("CombatState")
local effectRemote = remotes:WaitForChild("CombatEffect")

local combatFolder = script.Parent:WaitForChild("Combat")
local hitDetection = require(combatFolder:WaitForChild("HitDetection"))
local combatPhysics = require(combatFolder:WaitForChild("CombatPhysics"))

local states = {}
local requestHistory = {}

local function canAct(state)
	return state
		and state.humanoid
		and state.humanoid.Health > 0
		and not state.blocking
		and os.clock() >= state.stunUntil
		and os.clock() >= state.actionLockUntil
end

local function actionIsValid(state, actionId)
	return states[state.player] == state
		and state.actionId == actionId
		and state.humanoid.Health > 0
		and os.clock() >= state.stunUntil
end

local function updateMoveState(state)
	local humanoid = state.humanoid
	if not humanoid or not humanoid.Parent or humanoid.Health <= 0 then
		return
	end
	if state.blocking or os.clock() < state.stunUntil then
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
		humanoid.JumpHeight = 0
	elseif state.currentAction then
		humanoid.WalkSpeed = state.originalWalkSpeed * 0.25
		humanoid.JumpPower = state.originalJumpPower
		humanoid.JumpHeight = state.originalJumpHeight
	else
		humanoid.WalkSpeed = state.originalWalkSpeed
		humanoid.JumpPower = state.originalJumpPower
		humanoid.JumpHeight = state.originalJumpHeight
	end
end

local function makePublicState(state)
	local cooldowns = {
		Dash = math.max(0, state.cooldowns.dash - os.clock()),
	}
	for abilityName in pairs(config.Abilities) do
		cooldowns[abilityName] = math.max(0, state.cooldowns[abilityName] - os.clock())
	end
	return {
		Animation = state.animation,
		AnimationDuration = state.animationDuration,
		AnimationSerial = state.animationSerial,
		Combo = state.comboStep,
		Blocking = state.blocking,
		Stunned = os.clock() < state.stunUntil,
		Airborne = state.rootPart.Parent and hitDetection.isAirborne(state.character, state.rootPart) or false,
		Cooldowns = cooldowns,
	}
end

local function replicate(state)
	stateRemote:FireAllClients({
		Player = state.player,
		State = makePublicState(state),
	})
end

local function setAnimation(state, animationName, duration)
	state.animation = animationName
	state.animationDuration = duration or 0.3
	state.animationSerial += 1
	replicate(state)
end

local function startAction(state, actionName, duration, lockDuration, animationName)
	state.actionId += 1
	local actionId = state.actionId
	state.currentAction = actionName
	state.actionLockUntil = os.clock() + (lockDuration or duration)
	setAnimation(state, animationName, duration)
	updateMoveState(state)
	task.delay(duration, function()
		if states[state.player] == state and state.actionId == actionId then
			state.currentAction = nil
			updateMoveState(state)
			if state.animation == animationName and not state.blocking and os.clock() >= state.stunUntil then
				setAnimation(state, "Idle", 0.2)
			end
		end
	end)
	return actionId
end

local function interrupt(state, animationName, hitstun)
	if states[state.player] ~= state or state.humanoid.Health <= 0 then
		return
	end
	state.actionId += 1
	state.currentAction = nil
	state.actionLockUntil = 0
	state.comboStep = 0
	state.lastPunchAt = 0
	state.blocking = false
	state.stunUntil = os.clock() + hitstun
	setAnimation(state, animationName, hitstun + 0.25)
	updateMoveState(state)
	if state.humanoid:GetState() ~= Enum.HumanoidStateType.Dead then
		state.humanoid:ChangeState(Enum.HumanoidStateType.Stunned)
	end
	task.delay(hitstun + 0.05, function()
		if states[state.player] == state and state.stunUntil <= os.clock() and state.humanoid.Health > 0 then
			if state.humanoid:GetState() == Enum.HumanoidStateType.Stunned then
				state.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
			end
			updateMoveState(state)
			if not state.currentAction and not state.blocking and state.animation == animationName then
				setAnimation(state, "Idle", 0.2)
			end
			replicate(state)
		end
	end)
end

local function applyHit(attackerState, target, baseDamage, options)
	options = options or {}
	local targetState = target.player and states[target.player]
	local direction = target.rootPart.Position - attackerState.rootPart.Position
	if direction.Magnitude < 0.001 then
		direction = attackerState.rootPart.CFrame.LookVector
	else
		direction = direction.Unit
	end
	if options.direction then
		direction = options.direction
	end
	local blocked = targetState
		and targetState.blocking
		and hitDetection.isFrontBlocked(target.rootPart, attackerState.rootPart)
	local damage = baseDamage
	if blocked then
		damage = baseDamage * config.Block.DamageMultiplier
	end
	target.humanoid:TakeDamage(damage)
	if blocked then
		combatPhysics.knockback(target.rootPart, direction, (options.knockback or 8) * 0.15, 0)
	else
		combatPhysics.knockback(target.rootPart, direction, options.knockback or 10, options.upward or 3)
		if targetState and target.humanoid.Health > 0 then
			interrupt(targetState, options.reaction or "HitReact", options.hitstun or 0.25)
		end
	end
	effectRemote:FireAllClients({
		Kind = options.kind or "Punch",
		Position = target.rootPart.Position,
		Direction = direction,
		Attacker = attackerState.player,
		Target = target.player,
		Combo = options.combo or 0,
		Blocked = blocked or false,
	})
end

local function requestPunch(state)
	if not canAct(state) then
		return
	end
	local currentTime = os.clock()
	if currentTime - state.lastPunchAt > config.ComboResetWindow or state.comboStep >= #config.Combo then
		state.comboStep = 0
	end
	state.comboStep += 1
	local step = state.comboStep
	local hit = config.Combo[step]
	state.lastPunchAt = currentTime
	task.delay(config.ComboResetWindow, function()
		if states[state.player] == state and state.lastPunchAt == currentTime and state.comboStep > 0 and os.clock() - state.lastPunchAt >= config.ComboResetWindow then
			state.comboStep = 0
			replicate(state)
		end
	end)
	local actionId = startAction(state, "Punch" .. step, hit.Duration, hit.HitTime + 0.08, hit.Animation)
	task.delay(hit.HitTime, function()
		if not actionIsValid(state, actionId) then
			return
		end
		local targets = hitDetection.getTargets(state.player, state.rootPart, hit.Range, hit.Arc)
		for _, target in ipairs(targets) do
			applyHit(state, target, hit.Damage, {
				kind = step == #config.Combo and "ComboFinisher" or "Punch",
				combo = step,
				knockback = hit.Knockback,
				upward = step == #config.Combo and 10 or 3,
				hitstun = hit.HitStun,
				reaction = step == #config.Combo and "Knockback" or "HitReact",
			})
		end
	end)
end

local function requestBlock(state, active)
	if typeof(active) ~= "boolean" then
		return
	end
	if active then
		if state.humanoid.Health <= 0 or os.clock() < state.stunUntil then
			return
		end
		state.actionId += 1
		state.currentAction = nil
		state.comboStep = 0
		state.blocking = true
		setAnimation(state, "Block", 0.25)
		updateMoveState(state)
	else
		if not state.blocking then
			return
		end
		state.blocking = false
		updateMoveState(state)
		if os.clock() >= state.stunUntil then
			setAnimation(state, "Idle", 0.2)
		end
	end
	replicate(state)
end

local function requestDash(state, directionName)
	if not canAct(state) or os.clock() < state.cooldowns.dash then
		return
	end
	local direction = hitDetection.getDirection(state.rootPart, directionName)
	if not direction then
		return
	end
	state.cooldowns.dash = os.clock() + config.Dash.Cooldown
	startAction(state, "Dash", config.Dash.Duration, config.Dash.Duration, "Dash" .. directionName)
	combatPhysics.applyVelocity(state.rootPart, direction * config.Dash.Speed, config.Dash.Duration)
	effectRemote:FireAllClients({
		Kind = "Dash",
		Position = state.rootPart.Position - direction * 2,
		Direction = direction,
		Attacker = state.player,
	})
end

local function requestAbility(state, abilityName)
	local ability = config.Abilities[abilityName]
	if not ability or not canAct(state) or os.clock() < state.cooldowns[abilityName] then
		return
	end
	state.cooldowns[abilityName] = os.clock() + ability.Cooldown
	local actionId = startAction(state, abilityName, ability.Duration, ability.Duration, ability.Animation)

	if abilityName == "Uppercut" then
		combatPhysics.applyVelocity(state.rootPart, Vector3.new(0, 8, 0), 0.18)
		task.delay(ability.HitTime, function()
			if not actionIsValid(state, actionId) then
				return
			end
			local targets = hitDetection.getTargets(state.player, state.rootPart, ability.Range, ability.Arc)
			for _, target in ipairs(targets) do
				applyHit(state, target, ability.Damage, {
					kind = "Uppercut",
					knockback = ability.Knockback,
					upward = ability.Upward,
					hitstun = ability.HitStun,
					reaction = "Knockback",
				})
			end
		end)
	elseif abilityName == "Downslam" then
		if hitDetection.isAirborne(state.character, state.rootPart) then
			local forward = state.rootPart.CFrame.LookVector
			combatPhysics.applyVelocity(state.rootPart, Vector3.new(0, -46, 0) + forward * 8, 0.38)
		end
		task.delay(ability.HitTime, function()
			if not actionIsValid(state, actionId) then
				return
			end
			local impactPosition = hitDetection.getGroundPosition(state.character, state.rootPart)
			local targets = hitDetection.getTargetsInRadius(state.player, impactPosition, ability.Radius, true)
			for _, target in ipairs(targets) do
				local direction = target.rootPart.Position - impactPosition
				if direction.Magnitude < 0.001 then
					direction = state.rootPart.CFrame.LookVector
				else
					direction = direction.Unit
				end
				applyHit(state, target, ability.Damage, {
					kind = "GroundSlam",
					direction = direction,
					knockback = ability.Knockback,
					upward = ability.Upward,
					hitstun = ability.HitStun,
					reaction = "Knockback",
				})
			end
			effectRemote:FireAllClients({
				Kind = "GroundSlam",
				Position = impactPosition,
				Direction = state.rootPart.CFrame.LookVector,
				Attacker = state.player,
			})
		end)
	elseif abilityName == "Shockwave" then
		task.delay(ability.HitTime, function()
			if not actionIsValid(state, actionId) then
				return
			end
			local origin = state.rootPart.Position
			local targets = hitDetection.getTargetsInRadius(state.player, origin, ability.Radius)
			for _, target in ipairs(targets) do
				local direction = target.rootPart.Position - origin
				if direction.Magnitude < 0.001 then
					direction = state.rootPart.CFrame.LookVector
				else
					direction = direction.Unit
				end
				applyHit(state, target, ability.Damage, {
					kind = "Shockwave",
					direction = direction,
					knockback = ability.Knockback,
					upward = ability.Upward,
					hitstun = ability.HitStun,
					reaction = "Knockback",
				})
			end
			effectRemote:FireAllClients({
				Kind = "Shockwave",
				Position = hitDetection.getGroundPosition(state.character, state.rootPart),
				Direction = state.rootPart.CFrame.LookVector,
				Attacker = state.player,
			})
		end)
	elseif abilityName == "Finisher" then
		task.delay(ability.HitTime, function()
			if not actionIsValid(state, actionId) then
				return
			end
			local targets = hitDetection.getTargets(state.player, state.rootPart, ability.Range, ability.Arc)
			for _, target in ipairs(targets) do
				applyHit(state, target, ability.Damage, {
					kind = "Finisher",
					knockback = ability.Knockback,
					upward = ability.Upward,
					hitstun = ability.HitStun,
					reaction = "Knockback",
				})
			end
		end)
	end
end

local function allowRequest(player)
	local currentTime = os.clock()
	local history = requestHistory[player] or {}
	while #history > 0 and currentTime - history[1] > 1 do
		table.remove(history, 1)
	end
	if #history >= config.RequestRateLimit then
		return false
	end
	table.insert(history, currentTime)
	requestHistory[player] = history
	return true
end

requestRemote.OnServerEvent:Connect(function(player, payload)
	local state = states[player]
	if not state or not state.rootPart.Parent or state.humanoid.Health <= 0 then
		return
	end
	if typeof(payload) ~= "table" or typeof(payload.Action) ~= "string" or not allowRequest(player) then
		return
	end
	local action = payload.Action
	if action == "Punch" then
		requestPunch(state)
	elseif action == "Block" then
		requestBlock(state, payload.Active)
	elseif action == "Dash" then
		requestDash(state, payload.Direction)
	elseif config.Abilities[action] then
		requestAbility(state, action)
	end
end)

local function setupCharacter(player, character)
	local existingState = states[player]
	if existingState and existingState.character == character then
		return
	end
	local humanoid = character:WaitForChild("Humanoid")
	local rootPart = character:WaitForChild("HumanoidRootPart")
	local state = {
		player = player,
		character = character,
		humanoid = humanoid,
		rootPart = rootPart,
		originalWalkSpeed = humanoid.WalkSpeed,
		originalJumpPower = humanoid.JumpPower,
		originalJumpHeight = humanoid.JumpHeight,
		cooldowns = {
			dash = 0,
		},
		actionId = 0,
		actionLockUntil = 0,
		currentAction = nil,
		comboStep = 0,
		lastPunchAt = 0,
		stunUntil = 0,
		blocking = false,
		animation = "Idle",
		animationDuration = 0.2,
		animationSerial = 0,
	}
	for abilityName in pairs(config.Abilities) do
		state.cooldowns[abilityName] = 0
	end
	states[player] = state
	humanoid.Died:Connect(function()
		if states[player] ~= state then
			return
		end
		state.actionId += 1
		state.currentAction = nil
		state.blocking = false
		state.stunUntil = 0
		state.animation = "Idle"
		state.animationDuration = 0.2
		state.animationSerial += 1
		replicate(state)
	end)
	replicate(state)
end

local function onPlayerAdded(player)
	requestHistory[player] = {}
	player.CharacterAdded:Connect(function(character)
		setupCharacter(player, character)
	end)
	if player.Character then
		setupCharacter(player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
	requestHistory[player] = nil
end)

for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end
