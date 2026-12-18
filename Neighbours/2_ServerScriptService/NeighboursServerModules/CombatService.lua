--!strict
-- NEIGHBOURS // CombatService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Server-authoritative unarmed combat: punches, combos, heavy attacks, blocking, dodging,
-- stun, knockback, hit reactions, knockdowns. All animations are procedural Motor6D C0
-- tweens run on the server, so they replicate to every client with no uploaded animation assets.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Config = require(Shared:WaitForChild("Config"))
local Util = require(Shared:WaitForChild("Util"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))

local CombatService = {}

local DataServiceModule: any = nil
local RagdollService: any = nil

local CombatRemote: RemoteEvent
local EffectsRemote: RemoteEvent

type CombatState = {
	LastPunch: number,
	LastHeavy: number,
	LastDodge: number,
	Combo: number,
	ComboExpire: number,
	Blocking: boolean,
	StunnedUntil: number,
}

local states: {[Player]: CombatState} = {}

-- ================================================================ rig helpers

local function findJoint(character: Model, names: {string}): Motor6D?
	for _, name in ipairs(names) do
		local joint = character:FindFirstChild(name, true)
		if joint and joint:IsA("Motor6D") then
			return joint
		end
	end
	return nil
end

local function getRightShoulder(character: Model): Motor6D?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15 then
		return findJoint(character, { "RightShoulder" })
	end
	return findJoint(character, { "Right Shoulder" })
end

local function getLeftShoulder(character: Model): Motor6D?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15 then
		return findJoint(character, { "LeftShoulder" })
	end
	return findJoint(character, { "Left Shoulder" })
end

local function getNeck(character: Model): Motor6D?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15 then
		return findJoint(character, { "Neck" })
	end
	return findJoint(character, { "Neck" })
end

local originalC0s: {[Motor6D]: CFrame} = {}
local cleanupCharacters: {[Model]: boolean} = {}

-- Tween a joint's C0 to original * offset, then back after holdTime.
local function poseJoint(joint: Motor6D, offset: CFrame, holdTime: number, tweenTime: number?)
	tweenTime = tweenTime or 0.08
	if originalC0s[joint] == nil then
		originalC0s[joint] = joint.C0
		local character = joint:FindFirstAncestorOfClass("Model")
		if character then
			cleanupCharacters[character] = true
		end
	end
	local original = originalC0s[joint] :: CFrame

	local posed = original * offset
	TweenService:Create(joint, TweenInfo.new(tweenTime :: number, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { C0 = posed }):Play()
	task.delay(tweenTime :: number + holdTime, function()
		if joint.Parent then
			TweenService:Create(joint, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { C0 = original }):Play()
		end
	end)
end

-- ================================================================ effects

local function playEffectNear(position: Vector3, payload: {any})
	if EffectsRemote then
		Util.fireAllClientsInRadius(position, 220, EffectsRemote, payload)
	end
end

local function effectSound(position: Vector3, soundName: string)
	playEffectNear(position, { Type = "Sound", Name = soundName, Position = position })
end

-- ================================================================ combat core

local function getState(player: Player): CombatState
	local state = states[player]
	if not state then
		state = {
			LastPunch = 0,
			LastHeavy = 0,
			LastDodge = 0,
			Combo = 0,
			ComboExpire = 0,
			Blocking = false,
			StunnedUntil = 0,
		}
		states[player] = state
	end
	return state
end

function CombatService.isStunned(player: Player): boolean
	local state = states[player]
	if state and os.clock() < state.StunnedUntil then
		return true
	end
	local character = player.Character
	if character and character:GetAttribute("Stunned") then
		return true
	end
	return false
end

function CombatService.canFight(player: Player): boolean
	local character = player.Character
	if not character then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end
	if character:GetAttribute("InSafeZone") then
		return false
	end
	if character:GetAttribute("Ragdolled") then
		return false
	end
	if CombatService.isStunned(player) then
		return false
	end
	return true
end

-- Central damage application. `kind`: "Punch" | "Heavy" | "Finisher" | "Melee" | "Bullet"
function CombatService.applyHit(attacker: Player?, victimModel: Model, damage: number, kind: string, hitPart: BasePart?)
	local victimPlayer = Players:GetPlayerFromCharacter(victimModel)
	local humanoid = victimModel:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	if victimModel:GetAttribute("GetUpProtect") and kind ~= "Finisher" then
		return
	end
	if victimModel:GetAttribute("InSafeZone") then
		local hudRemote = Remotes.getEvent("HUDState")
		if victimPlayer and hudRemote then
			hudRemote:FireClient(victimPlayer, "Notify", "You are in a safe zone")
		end
		return
	end

	-- attacker protection from own friendly fire / self hit
	if victimPlayer and attacker == victimPlayer then
		return
	end

	local hitPosition = (hitPart and hitPart.Position) or (victimModel:FindFirstChild("HumanoidRootPart") :: BasePart?).Position

	-- blocking reduces melee/punch damage
	if victimModel:GetAttribute("Blocking") and (kind == "Punch" or kind == "Heavy" or kind == "Melee") then
		damage *= (1 - Config.Combat.BlockDamageReduction)
		effectSound(hitPosition, "Block")
		playEffectNear(hitPosition, { Type = "BlockSpark", Position = hitPosition })
	end

	-- ragdolled victims take finisher damage
	if victimModel:GetAttribute("Ragdolled") then
		damage *= 1.5
	end

	-- armour absorption (server data, works for players)
	if victimPlayer then
		local profile = DataServiceModule.getProfile(victimPlayer)
		if profile and profile.Armour > 0 then
			local absorbed = math.min(profile.Armour, damage * 0.6)
			profile.Armour -= absorbed
			damage -= absorbed
			DataServiceModule.markDirty(victimPlayer)
			DataServiceModule.broadcastProfile(victimPlayer)
		end
	end

	local wasRagdolled = victimModel:GetAttribute("Ragdolled") == true
	local newHealth = humanoid.Health - damage
	humanoid:TakeDamage(damage)

	-- effects
	effectSound(hitPosition, "PunchHit")
	playEffectNear(hitPosition, {
		Type = "HitSpark",
		Position = hitPosition,
		Amount = damage,
		Attacker = attacker and attacker.Name or "The streets",
		Victim = victimPlayer and victimPlayer.Name or victimModel.Name,
	})
	if attacker then
		playEffectNear(hitPosition, { Type = "Hitmarker", Player = attacker.Name, Amount = damage })
	end

	if attacker then
		local profile = DataServiceModule.getProfile(attacker)
		if profile and (kind == "Punch" or kind == "Heavy" or kind == "Finisher") then
			profile.Stats.Punches += 1
			DataServiceModule.markDirty(attacker)
		end
	end

	if newHealth <= 0 then
		if attacker then
			local profile = DataServiceModule.getProfile(attacker)
			if profile then
				profile.Stats.Kills += 1
				DataServiceModule.markDirty(attacker)
			end
		end
		return
	end

	-- knockdown logic: at low health (and not already down), ragdoll instead of dying instantly
	if humanoid.Health <= Config.Combat.KnockdownAtHealth and not wasRagdolled and kind ~= "Bullet" then
		humanoid.Health = math.max(humanoid.Health, 1)
		RagdollService.knockdown(victimModel, Config.Combat.RagdollDuration)
		effectSound(hitPosition, "Knockdown")
		playEffectNear(hitPosition, { Type = "Knockdown", Character = victimModel })
		return
	end

	-- stun + hit reaction for standing victims
	if victimPlayer then
		local state = getState(victimPlayer)
		state.StunnedUntil = os.clock() + Config.Combat.StunDurationOnHit
	end
	victimModel:SetAttribute("Stunned", true)
	task.delay(Config.Combat.StunDurationOnHit, function()
		if not victimModel:GetAttribute("Ragdolled") then
			victimModel:SetAttribute("Stunned", false)
		end
	end)

	-- hit reaction animation
	local neck = getNeck(victimModel)
	if neck then
		poseJoint(neck, CFrame.Angles(math.rad(-18), 0, 0), 0.1)
	end

	-- knockback
	local root = victimModel:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and attacker then
		local attackerRoot = Util.getRoot(attacker)
		if attackerRoot then
			local direction = (root.Position - attackerRoot.Position)
			direction = Vector3.new(direction.X, 0, direction.Z)
			if direction.Magnitude > 0.05 then
				local force = Config.Combat.KnockbackForce * (kind == "Finisher" and 1.6 or (kind == "Heavy" and 1.3 or 1))
				root.AssemblyLinearVelocity = Util.clampMagnitude(direction.Unit, 1) * force + Vector3.new(0, 14, 0)
			end
		end
	end
end

-- ================================================================ punch handling

local function doPunchSwing(character: Model, arm: "Right" | "Left")
	local shoulder = (arm == "Right") and getRightShoulder(character) or getLeftShoulder(character)
	if not shoulder then
		return
	end
	-- forward extension: rotate arm up through the front plane
	local offset = (arm == "Right")
		and CFrame.Angles(0, 0, math.rad(88))
		or CFrame.Angles(0, 0, math.rad(-88))
	poseJoint(shoulder, offset, 0.1, 0.06)
end

-- Exposed for WeaponService: hold a pose (e.g. aiming) for `holdTime` seconds.
function CombatService.poseArm(character: Model, arm: "Right" | "Left", holdTime: number)
	local shoulder = (arm == "Right") and getRightShoulder(character) or getLeftShoulder(character)
	if not shoulder then
		return
	end
	local offset = (arm == "Right")
		and CFrame.Angles(0, 0, math.rad(88))
		or CFrame.Angles(0, 0, math.rad(-88))
	poseJoint(shoulder, offset, holdTime, 0.1)
end

local function findPunchTarget(attacker: Player): (Model?, BasePart?)
	local attackerRoot = Util.getRoot(attacker)
	local attackerChar = attacker.Character
	if not attackerRoot or not attackerChar then
		return nil, nil
	end
	local look = attackerRoot.CFrame.LookVector
	local best: Model? = nil
	local bestPart: BasePart? = nil
	local bestScore = -1

	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= attacker then
			local character = player.Character
			local root = Util.getRoot(player)
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if character and root and humanoid and humanoid.Health > 0 then
				local offset = root.Position - attackerRoot.Position
				local flat = Vector3.new(offset.X, 0, offset.Z)
				if flat.Magnitude <= Config.Combat.PunchRange then
					local direction = flat.Magnitude > 0.05 and flat.Unit or look
					local dot = direction:Dot(Vector3.new(look.X, 0, look.Z).Unit)
					if dot > 0.25 and dot > bestScore then
						if Util.hasLineOfSight(attackerRoot.Position, root.Position, { attackerChar, character }) then
							best = character
							bestPart = root
							bestScore = dot
						end
					end
				end
			end
		end
	end
	return best, bestPart
end

local function handlePunch(player: Player, heavy: boolean)
	if not CombatService.canFight(player) then
		return
	end
	local character = player.Character :: Model
	if character:GetAttribute("Blocking") then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = Util.getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end

	local now = os.clock()
	local state = getState(player)

	if heavy then
		if now - state.LastHeavy < Config.Combat.HeavyCooldown then
			return
		end
		state.LastHeavy = now
	else
		if now - state.LastPunch < Config.Combat.PunchCooldown then
			return
		end
		state.LastPunch = now
		if now > state.ComboExpire then
			state.Combo = 0
		end
		state.Combo += 1
		state.ComboExpire = now + Config.Combat.MaxComboWindow
	end

	-- animation: alternate arms; 3rd combo hit is the finisher (both arms)
	local isFinisher = (not heavy) and state.Combo >= 3
	if isFinisher then
		state.Combo = 0
		doPunchSwing(character, "Right")
		task.delay(0.1, function()
			if character.Parent then
				doPunchSwing(character, "Left")
			end
		end)
	else
		doPunchSwing(character, (state.Combo % 2 == 0) and "Left" or "Right")
	end

	local rootPos = root.Position
	effectSound(rootPos, "PunchSwing")

	-- hit resolution happens shortly into the swing
	task.delay(heavy and 0.22 or 0.14, function()
		if not character.Parent or humanoid.Health <= 0 then
			return
		end
		local victim, victimPart = findPunchTarget(player)
		if not victim or not victimPart then
			return
		end

		local kind = "Punch"
		local damage = Config.Combat.PunchDamage
		if heavy then
			kind = "Heavy"
			damage = Config.Combat.HeavyPunchDamage
		elseif isFinisher then
			kind = "Finisher"
			damage = Config.Combat.PunchDamage * Config.Combat.ComboFinisherMultiplier
		end

		CombatService.applyHit(player, victim, damage, kind, victimPart)
	end)
end

local function handleBlock(player: Player, blocking: boolean)
	local character = player.Character
	if not character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local state = getState(player)
	state.Blocking = blocking
	character:SetAttribute("Blocking", blocking)

	if blocking then
		local right = getRightShoulder(character)
		local left = getLeftShoulder(character)
		if right then
			poseJoint(right, CFrame.Angles(0, 0, math.rad(65)), 999, 0.1)
		end
		if left then
			poseJoint(left, CFrame.Angles(0, 0, math.rad(-65)), 999, 0.1)
		end
		effectSound((Util.getRoot(player) :: BasePart).Position, "Block")
	else
		-- restore by re-posing briefly
		local right = getRightShoulder(character)
		local left = getLeftShoulder(character)
		if right then
			poseJoint(right, CFrame.Angles(0, 0, 0), 0, 0.12)
		end
		if left then
			poseJoint(left, CFrame.Angles(0, 0, 0), 0, 0.12)
		end
	end
end

local function handleDodge(player: Player, direction: Vector3)
	local character = player.Character
	local root = Util.getRoot(player)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	if not CombatService.canFight(player) then
		return
	end
	local state = getState(player)
	local now = os.clock()
	if now - state.LastDodge < Config.Combat.DodgeCooldown then
		return
	end
	state.LastDodge = now

	if direction.Magnitude > 1 then
		direction = direction.Unit
	end
	if direction.Magnitude < 0.1 then
		direction = root.CFrame.LookVector
	end

	character:SetAttribute("Dodging", true)
	root.AssemblyLinearVelocity = direction * Config.Combat.DodgeForce + Vector3.new(0, 10, 0)
	effectSound(root.Position, "Dodge")
	task.delay(Config.Combat.DodgeDuration, function()
		character:SetAttribute("Dodging", false)
	end)
end

-- ================================================================ lifecycle

function CombatService.wire(dataService: any, services: {[string]: any})
	DataServiceModule = dataService
	RagdollService = services["RagdollService"]
end

function CombatService.start()
	CombatRemote = Remotes.getEvent("Combat") :: RemoteEvent
	EffectsRemote = Remotes.getEvent("Effects") :: RemoteEvent

	CombatRemote.OnServerEvent:Connect(function(player, action, arg)
		if type(action) ~= "string" then
			return
		end
		if action == "Punch" then
			handlePunch(player, false)
		elseif action == "Heavy" then
			handlePunch(player, true)
		elseif action == "Block" and type(arg) == "boolean" then
			handleBlock(player, arg)
		elseif action == "Dodge" and typeof(arg) == "Vector3" then
			handleDodge(player, arg)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(30)
			for joint in pairs(originalC0s) do
				if not joint:IsDescendantOf(workspace) then
					originalC0s[joint] = nil
				end
			end
			for character in pairs(cleanupCharacters) do
				if not character.Parent then
					cleanupCharacters[character] = nil
				end
			end
		end
	end)
end

return CombatService
