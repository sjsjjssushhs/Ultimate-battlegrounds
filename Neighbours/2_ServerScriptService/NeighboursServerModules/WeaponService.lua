--!strict
-- NEIGHBOURS // WeaponService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Builds every gun/melee tool procedurally from WeaponDefinitions recipes (no model assets),
-- and validates all firing, swinging and reloading on the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))
local WeaponDefinitions = require(Shared:WaitForChild("WeaponDefinitions"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))

local WeaponService = {}

local DataServiceModule: any = nil
local CombatService: any = nil
local InventoryServiceModule: any = nil

local WeaponRemote: RemoteEvent

type EquippedState = {
	WeaponId: string,
	Tool: Tool,
	LastFire: number,
	ReloadToken: number,
}

local equipped: {[Player]: EquippedState} = {}
local sessionMags: {[Player]: {[string]: number}} = {}

-- ================================================================ tool building

local function buildWeaponModel(weapon: (typeof(WeaponDefinitions.get("x"))), handle: BasePart)
	for _, partDef in ipairs(weapon.Parts) do
		local part: BasePart
		if partDef.Shape == "Cylinder" then
			part = Instance.new("Part")
		elseif partDef.Shape == "Wedge" then
			part = Instance.new("WedgePart")
		else
			part = Instance.new("Part")
		end
		part.Name = partDef.Name
		part.Color = partDef.Color
		part.Material = partDef.Material
		part.CanCollide = false
		part.Massless = true
		part.CastShadow = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth

		local offset = partDef.Offset * (weapon.ModelScale :: number)
		if partDef.Shape == "Cylinder" then
			-- recipes give (diameter, length, diameter); cylinders align their axis on X,
			-- so rebuild the size and rotate the axis onto Z (forward)
			local diameter = partDef.Size.X
			part.Size = Vector3.new(partDef.Size.Y, diameter, diameter) * (weapon.ModelScale :: number)
			offset = offset * CFrame.Angles(0, math.rad(90), 0)
		else
			part.Size = partDef.Size * (weapon.ModelScale :: number)
		end

		part.CFrame = handle.CFrame * offset
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = handle
		weld.Part1 = part
		weld.Parent = handle
		part.Parent = handle.Parent
	end
end

function WeaponService.buildTool(weaponId: string): Tool?
	local weapon = WeaponDefinitions.get(weaponId)
	if not weapon or weapon.Category == "Melee" and weaponId == "melee_fists" then
		return nil
	end

	local tool = Instance.new("Tool")
	tool.Name = weapon.Name
	tool.ToolTip = weapon.Description
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Grip = weapon.Grip
	tool:SetAttribute("WeaponId", weaponId)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.25, 0.25, 0.25) * (weapon.ModelScale :: number)
	handle.Color = weapon.BodyColor
	handle.Material = Enum.Material.Metal
	handle.CanCollide = false
	handle.Massless = true
	handle.Transparency = 1
	handle.Parent = tool

	buildWeaponModel(weapon :: any, handle)

	-- muzzle attachment for effect anchoring
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = weapon.MuzzleOffset * (weapon.ModelScale :: number)
	muzzle.Parent = handle

	-- fire sound anchored to the tool so everyone nearby hears it
	local fireSound = Instance.new("Sound")
	fireSound.Name = "FireSound"
	fireSound.SoundId = weapon.SoundFire
	fireSound.Volume = 0.85
	fireSound.RollOffMaxDistance = 220
	fireSound.Parent = handle

	local reloadSound = Instance.new("Sound")
	reloadSound.Name = "ReloadSound"
	reloadSound.SoundId = weapon.SoundReload
	reloadSound.Volume = 0.7
	reloadSound.Parent = handle

	return tool
end

-- ================================================================ equip / unequip

local function onToolUnequipped(player: Player, tool: Tool)
	local state = equipped[player]
	if state and state.Tool == tool then
		equipped[player] = nil
		InventoryServiceModule.syncInventory(player)
	end
end

function WeaponService.equip(player: Player, weaponId: string): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return false
	end
	local weapon = WeaponDefinitions.get(weaponId)
	if not weapon then
		return false
	end
	if weapon.Category == "Melee" then
		-- fists are always available; other melee equips like guns
		if weaponId == "melee_fists" then
			return false
		end
	end

	WeaponService.unequipCurrent(player)

	local tool = WeaponService.buildTool(weaponId)
	if not tool then
		return false
	end

	sessionMags[player] = sessionMags[player] or {}
	local mag = weapon.MagSize and (sessionMags[player][weaponId] or (weapon.MagSize :: number)) or 0

	equipped[player] = {
		WeaponId = weaponId,
		Tool = tool,
		LastFire = 0,
		ReloadToken = 0,
	}

	tool:SetAttribute("WeaponId", weaponId)
	tool.Unequipped:Connect(function()
		onToolUnequipped(player, tool)
	end)
	tool.Parent = player.Backpack
	humanoid:EquipTool(tool)

	InventoryServiceModule.syncInventory(player)
	return true
end

function WeaponService.unequipCurrent(player: Player)
	local state = equipped[player]
	if not state then
		return
	end
	local character = player.Character
	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid:UnequipTools()
		end
	end
	if state.Tool and state.Tool.Parent then
		state.Tool:Destroy()
	end
	equipped[player] = nil
	InventoryServiceModule.syncInventory(player)
end

function WeaponService.forceUnequip(player: Player, weaponId: string)
	local state = equipped[player]
	if state and state.WeaponId == weaponId then
		WeaponService.unequipCurrent(player)
	end
end

function WeaponService.getEquipped(player: Player): string?
	local state = equipped[player]
	if state then
		return state.WeaponId
	end
	return nil
end

function WeaponService.getEquippedTool(player: Player): Tool?
	local state = equipped[player]
	if state and state.Tool and state.Tool.Parent then
		return state.Tool
	end
	return nil
end

function WeaponService.getMagCount(player: Player): number?
	local state = equipped[player]
	if not state then
		return nil
	end
	local weapon = WeaponDefinitions.get(state.WeaponId)
	if weapon and weapon.MagSize then
		return getMag(player, state, weapon)
	end
	return nil
end

function WeaponService.clearPlayerAmmoState(player: Player)
	equipped[player] = nil
end

local function getMag(player: Player, state: EquippedState, weapon: any): number
	if not weapon.MagSize then
		return 0
	end
	sessionMags[player] = sessionMags[player] or {}
	local mag = sessionMags[player][state.WeaponId]
	if mag == nil then
		mag = weapon.MagSize :: number
		sessionMags[player][state.WeaponId] = mag
	end
	return mag
end

local function setMag(player: Player, state: EquippedState, value: number)
	sessionMags[player] = sessionMags[player] or {}
	sessionMags[player][state.WeaponId] = math.max(0, value)
end

local function applySpread(direction: Vector3, spreadDegrees: number): Vector3
	local spread = math.rad(spreadDegrees or 0)
	if spread <= 0 then
		return direction
	end
	local frame = CFrame.lookAt(Vector3.zero, direction.Unit)
	local angle = math.random() ^ 0.7 * spread
	local spin = math.random() * math.pi * 2
	local localDir = Vector3.new(math.cos(spin) * math.sin(angle), math.sin(spin) * math.sin(angle), -1)
	return frame:VectorToWorldSpace(localDir).Unit
end

-- ================================================================ firing

local function reserveKeyFor(weaponId: string): string
	local weapon = WeaponDefinitions.get(weaponId)
	if weapon and weapon.Category == "Shotgun" then
		return "Shell"
	end
	return "Light"
end

local function fireEffects(shooter: Player, tool: Tool, weapon: any, origin: Vector3, hitPosition: Vector3?)
	local handle = tool:FindFirstChild("Handle")
	if handle then
		local fireSound = handle:FindFirstChild("FireSound")
		if fireSound and fireSound:IsA("Sound") then
			fireSound:Play()
		end
	end
	local effects = Remotes.getEvent("Effects")
	if effects then
		local muzzlePos = origin
		if handle and handle:IsA("BasePart") then
			local muzzle = handle:FindFirstChild("Muzzle")
			if muzzle and muzzle:IsA("Attachment") then
				muzzlePos = muzzle.WorldPosition
			end
		end
		effects:FireAllClients({
			Type = "MuzzleFlash",
			Position = muzzlePos,
			Direction = (hitPosition and (hitPosition - muzzlePos).Unit) or Vector3.new(0, 0, -1),
		})
		if hitPosition then
			effects:FireAllClients({
				Type = "Tracer",
				From = muzzlePos,
				To = hitPosition,
			})
		end
	end
end

local function processRay(shooter: Player, weapon: any, origin: Vector3, direction: Vector3): (Vector3?, BasePart?, Instance?)
	local ignore: {Instance} = { shooter.Character :: Instance }
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = true

	local result = workspace:Raycast(origin, direction * (weapon.Range :: number), params)
	if result then
		return result.Position, result.Instance :: BasePart, result.Instance
	end
	return nil, nil, nil
end

local function handleFire(player: Player, weaponId: any, origin: any, direction: any)
	if type(weaponId) ~= "string" or typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then
		return
	end
	local state = equipped[player]
	if not state or state.WeaponId ~= weaponId then
		return
	end
	if not CombatService.canFight(player) then
		return
	end

	local weapon = WeaponDefinitions.get(weaponId)
	if not weapon or weapon.Category == "Melee" then
		return
	end

	local character = player.Character :: Model
	local root = Util.getRoot(player)
	if not root then
		return
	end

	-- rate of fire validation
	local now = os.clock()
	local minInterval = 1 / (weapon.FireRate :: number)
	if now - state.LastFire < minInterval * 0.9 then
		return
	end
	local mag = getMag(player, state, weapon)
	if mag <= 0 then
		-- dry click
		local handle = state.Tool:FindFirstChild("Handle")
		if handle then
			local click = handle:FindFirstChild("ReloadSound")
			if click and click:IsA("Sound") then
				click.TimePosition = 0
			end
		end
		return
	end

	-- sanity: origin must be near the player
	if (origin - root.Position).Magnitude > 12 then
		origin = root.Position
	end

	state.LastFire = now
	setMag(player, state, mag - 1)
	syncMag(player)

	local pellets = weapon.Pellets or 1
	local totalDamage = 0
	local headshots = 0
	local hitSomething = false
	local lastHitPos: Vector3? = nil

	for pellet = 1, pellets do
		local dir = applySpread(direction, weapon.Spread or 0)

		local hitPos, _, hitInstance = processRay(player, weapon, origin, dir)
		if hitPos and hitInstance then
			hitSomething = true
			lastHitPos = hitPos

			local hitCharacter = hitInstance:FindFirstAncestorOfClass("Model")
			local victimPlayer = hitCharacter and Players:GetPlayerFromCharacter(hitCharacter)
			if hitCharacter and victimPlayer and victimPlayer ~= player then
				local victimHumanoid = hitCharacter:FindFirstChildOfClass("Humanoid")
				if victimHumanoid and victimHumanoid.Health > 0 then
					local damage = weapon.Damage :: number

					-- damage falloff
					local distance = (hitPos - origin).Magnitude
					local falloffStart = weapon.FalloffStart or 60
					local falloffEnd = weapon.FalloffEnd or 150
					local falloffMin = weapon.FalloffMin or 0.5
					if distance > falloffStart then
						local t = math.clamp((distance - falloffStart) / math.max(falloffEnd - falloffStart, 1), 0, 1)
						damage *= 1 - (1 - falloffMin) * t
					end

					local hitPart = hitInstance :: BasePart
					if hitPart.Name == "Head" then
						damage *= weapon.HeadshotMultiplier or 1.5
						headshots += 1
					end

					-- dodge check
					if not (hitCharacter:GetAttribute("Dodging") and distance > 10) then
						CombatService.applyHit(player, hitCharacter, damage, "Bullet", hitPart)
					end
				end
			end

			-- impact effect on world geometry
			local effects = Remotes.getEvent("Effects")
			if effects then
				effects:FireAllClients({ Type = "Impact", Position = hitPos })
			end
		end
	end

	fireEffects(player, state.Tool, weapon, origin, lastHitPos)

	local magNow = getMag(player, state, weapon)
	if magNow <= 0 then
		InventoryServiceModule.syncInventory(player)
	end
end

function syncMag(player: Player)
	local state = equipped[player]
	if not state then
		return
	end
	local weapon = WeaponDefinitions.get(state.WeaponId)
	local inventory = InventoryServiceModule
	if weapon and weapon.MagSize then
		-- mag count is exposed to the client through the inventory sync payload
		inventory.syncInventory(player)
	end
end

local function handleReload(player: Player)
	local state = equipped[player]
	if not state then
		return
	end
	local weapon = WeaponDefinitions.get(state.WeaponId)
	local profile = DataServiceModule.getProfile(player)
	if not weapon or not weapon.MagSize or not profile then
		return
	end
	local mag = getMag(player, state, weapon)
	if mag >= (weapon.MagSize :: number) then
		return
	end
	local key = reserveKeyFor(state.WeaponId)
	local reserve = profile.Ammo[key]
	if reserve <= 0 then
		return
	end

	state.ReloadToken += 1
	local token = state.ReloadToken

	local handle = state.Tool:FindFirstChild("Handle")
	if handle then
		local reloadSound = handle:FindFirstChild("ReloadSound")
		if reloadSound and reloadSound:IsA("Sound") then
			reloadSound:Play()
		end
	end

	CombatService.poseArm(player.Character :: Model, "Left", (weapon.ReloadTime :: number) * 0.7)

	task.delay(weapon.ReloadTime :: number, function()
		if equipped[player] ~= state or state.ReloadToken ~= token then
			return
		end
		local freshProfile = DataServiceModule.getProfile(player)
		if not freshProfile then
			return
		end
		local freshReserve = freshProfile.Ammo[key]
		local need = (weapon.MagSize :: number) - getMag(player, state, weapon)
		local take = math.min(need, freshReserve)
		if take <= 0 then
			return
		end
		freshProfile.Ammo[key] -= take
		setMag(player, state, getMag(player, state, weapon) + take)
		DataServiceModule.markDirty(player)
		DataServiceModule.broadcastProfile(player)
		syncMag(player)
	end)
end

-- ================================================================ melee swinging

local function handleMeleeSwing(player: Player, weaponId: any)
	if type(weaponId) ~= "string" then
		return
	end
	local weapon = WeaponDefinitions.get(weaponId)
	if not weapon or weapon.Category ~= "Melee" then
		return
	end
	if not CombatService.canFight(player) then
		return
	end

	local state = equipped[player]
	local isFists = weaponId == "melee_fists"
	if not isFists and (not state or state.WeaponId ~= weaponId) then
		return
	end

	local character = player.Character :: Model
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = Util.getRoot(player)
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end

	local now = os.clock()
	if state then
		if now - state.LastFire < (weapon.MeleeCooldown :: number) * 0.9 then
			return
		end
		state.LastFire = now
	end

	CombatService.poseArm(character, "Right", 0.15)
	CombatService.poseArm(character, "Left", 0.15)

	local effects = Remotes.getEvent("Effects")
	if effects then
		effects:FireAllClients({ Type = "Sound", Name = "PunchSwing", Position = root.Position })
	end

	-- resolve hit slightly into the swing
	task.delay(0.12, function()
		if not character.Parent or humanoid.Health <= 0 then
			return
		end
		local look = root.CFrame.LookVector
		local best: Model? = nil
		local bestPart: BasePart? = nil
		local bestDot = 0.2

		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player then
				local otherChar = other.Character
				local otherRoot = Util.getRoot(other)
				local otherHumanoid = otherChar and otherChar:FindFirstChildOfClass("Humanoid")
				if otherChar and otherRoot and otherHumanoid and otherHumanoid.Health > 0 then
					local offset = otherRoot.Position - root.Position
					local flat = Vector3.new(offset.X, 0, offset.Z)
					if flat.Magnitude <= (weapon.MeleeRange :: number) then
						local dir = flat.Magnitude > 0.05 and flat.Unit or look
						local dot = dir:Dot(Vector3.new(look.X, 0, look.Z).Unit)
						if dot > bestDot and Util.hasLineOfSight(root.Position, otherRoot.Position, { character, otherChar }) then
							best = otherChar
							bestPart = otherRoot
							bestDot = dot
						end
					end
				end
			end
		end

		if best and bestPart then
			CombatService.applyHit(player, best, weapon.MeleeDamage :: number, "Melee", bestPart)
		end
	end)
end

-- ================================================================ lifecycle

function WeaponService.wire(dataService: any, services: {[string]: any})
	DataServiceModule = dataService
	CombatService = services["CombatService"]
end

function WeaponService.start()
	WeaponRemote = Remotes.getEvent("Weapon") :: RemoteEvent

	WeaponRemote.OnServerEvent:Connect(function(player, action, a, b, c)
		if type(action) ~= "string" then
			return
		end
		if action == "Fire" then
			handleFire(player, a, b, c)
		elseif action == "Reload" then
			handleReload(player)
		elseif action == "Melee" then
			handleMeleeSwing(player, a)
		end
		-- unarmed punches go through the Combat remote, handled by CombatService
	end)
end

return WeaponService
