--!nocheck
-- NEIGHBOURS // One-Command Installer
-- Paste this WHOLE file into the Roblox Studio COMMAND BAR and press Enter.
-- It creates every folder, script and module for the NEIGHBOURS systems with correct names,
-- and overwrites the source of any script it has installed before (safe to re-run).
-- Your map and any scripts that are not part of this installer are never touched.

local BUILD = {
	{ parent = {"ReplicatedStorage"}, class = "Folder", name = "NeighboursShared", src = nil },
	{ parent = {"ReplicatedStorage","NeighboursShared"}, class = "ModuleScript", name = "Config", src = [========[
--!strict
-- NEIGHBOURS // Shared Config
-- ModuleScript named "Config" inside ReplicatedStorage > NeighboursShared (Folder)

local Config = {}

Config.GameName = "NEIGHBOURS"
Config.StartingCash = 350
Config.StartingBank = 1000

Config.Combat = {
	PunchDamage = 9,
	HeavyPunchDamage = 18,
	ComboFinisherMultiplier = 2.0,
	PunchCooldown = 0.42,
	HeavyCooldown = 1.1,
	BlockDamageReduction = 0.65,
	BlockMovementMultiplier = 0.45,
	DodgeCooldown = 1.6,
	DodgeForce = 52,
	DodgeDuration = 0.28,
	PunchRange = 7.5,
	MeleeRange = 9.5,
	StunDurationOnHit = 0.35,
	KnockdownAtHealth = 15, -- below this health, hits knock down instead of killing instantly feel
	RagdollDuration = 3.2,
	KnockbackForce = 46,
	MaxComboWindow = 1.2,
}

Config.Weapons = {
	MaxEquippedSlots = 2,
	DefaultAmmo = 999999, -- pistol reserve handled per-ammo-pack purchase
}

Config.Economy = {
	TransferFeePercent = 0,
	MaxCash = 1000000,
	AutosaveInterval = 120,
}

Config.Vehicles = {
	MaxSpawnedPerPlayer = 2,
	VehicleStoreRadius = 60, -- studs from dealership pad where spawning is allowed
	LockDefault = true,
}

Config.Jobs = {
	PizzaPay = 95,
	TrashPay = 60,
	ShiftPayPerMinute = 140,
	PizzaDeliveries = 3,
	TrashBags = 6,
}

Config.SafeZones = {
	HealPerSecond = 4,
}

Config.Theme = {
	Background = Color3.fromRGB(18, 18, 22),
	Panel = Color3.fromRGB(26, 26, 32),
	PanelLight = Color3.fromRGB(38, 38, 46),
	Accent = Color3.fromRGB(255, 196, 37),
	AccentAlt = Color3.fromRGB(120, 200, 255),
	Danger = Color3.fromRGB(235, 77, 61),
	Success = Color3.fromRGB(88, 200, 120),
	Text = Color3.fromRGB(240, 240, 245),
	TextDim = Color3.fromRGB(160, 160, 172),
	Font = Enum.Font.GothamBold,
	FontLight = Enum.Font.Gotham,
}

return Config
]========] },
	{ parent = {"ReplicatedStorage"}, class = "Folder", name = "NeighboursShared", src = nil },
	{ parent = {"ReplicatedStorage","NeighboursShared"}, class = "ModuleScript", name = "Util", src = [========[
--!strict
-- NEIGHBOURS // Util
-- ModuleScript named "Util" inside ReplicatedStorage > NeighboursShared (Folder)

local Util = {}

function Util.formatMoney(amount: number): string
	local negative = amount < 0
	amount = math.abs(math.floor(amount + 0.5))
	local formatted = tostring(amount)
	while true do
		local replaced
		formatted, replaced = formatted:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if replaced == 0 then break end
	end
	return (negative and "-$" or "$") .. formatted
end

function Util.round(n: number, multiple: number?): number
	multiple = multiple or 1
	return math.floor(n / multiple + 0.5) * multiple
end

function Util.clampMagnitude(v: Vector3, max: number): Vector3
	if v.Magnitude > max then
		return v.Unit * max
	end
	return v
end

function Util.getCharacter(player: Player): Model?
	return player.Character
end

function Util.getHumanoid(player: Player): Humanoid?
	local char = player.Character
	if char then
		return char:FindFirstChildOfClass("Humanoid")
	end
	return nil
end

function Util.getRoot(player: Player): BasePart?
	local char = player.Character
	if char then
		return char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	end
	return nil
end

function Util.distanceBetween(a: Vector3, b: Vector3): number
	return (a - b).Magnitude
end

-- Returns true if a raycast between the two points is not blocked by map geometry
function Util.hasLineOfSight(from: Vector3, to: Vector3, ignoreList: {Instance}): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignoreList
	local direction = to - from
	local result = workspace:Raycast(from, direction, params)
	return result == nil
end

function Util.makeIgnoredForRay(player: Player): {Instance}
	local list: {Instance} = {}
	local char = player.Character
	if char then table.insert(list, char) end
	return list
end

-- Create a basic part quickly (server-side building helper)
local function base(props: {[string]: any}, className: string): Instance
	local inst = Instance.new(className)
	for key, value in pairs(props) do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	if props.Parent then inst.Parent = props.Parent end
	return inst
end

function Util.part(props: {[string]: any}): Part
	local p = base(props, "Part") :: Part
	p.Anchored = p.Anchored == nil and true or p.Anchored
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

function Util.wedge(props: {[string]: any}): WedgePart
	local p = base(props, "WedgePart") :: WedgePart
	p.Anchored = p.Anchored == nil and true or p.Anchored
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

function Util.mesh(props: {[string]: any}, className: string): Instance
	return base(props, className)
end

function Util.sound(props: {[string]: any}): Sound
	return base(props, "Sound") :: Sound
end

function Util.fireAllClientsInRadius(position: Vector3, radius: number, remote: RemoteEvent, ...: any)
	for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
		local root = Util.getRoot(player)
		if root and (root.Position - position).Magnitude <= radius then
			remote:FireClient(player, ...)
		end
	end
end

function Util.deepCopy(tbl: {[any]: any}): {[any]: any}
	local copy: {[any]: any} = {}
	for k, v in pairs(tbl) do
		if type(v) == "table" then
			copy[k] = Util.deepCopy(v)
		else
			copy[k] = v
		end
	end
	return copy
end

return Util
]========] },
	{ parent = {"ReplicatedStorage"}, class = "Folder", name = "NeighboursShared", src = nil },
	{ parent = {"ReplicatedStorage","NeighboursShared"}, class = "ModuleScript", name = "Remotes", src = [========[
--!strict
-- NEIGHBOURS // Remotes
-- ModuleScript named "Remotes" inside ReplicatedStorage > NeighboursShared (Folder)
-- The server creates every RemoteEvent/Function at startup. The client only ever waits for them,
-- so you never have to build remote objects by hand in Studio.

local Remotes = {}

local FOLDER_NAME = "NeighboursRemotes"

-- name -> className
local DEFINITIONS: {[string]: string} = {
	Combat = "RemoteEvent",
	Weapon = "RemoteEvent",
	WeaponEquip = "RemoteEvent",
	Economy = "RemoteEvent",
	EconomyQuery = "RemoteFunction",
	Vehicle = "RemoteEvent",
	VehicleState = "RemoteEvent",
	Inventory = "RemoteEvent",
	Shop = "RemoteFunction",
	CharacterCustom = "RemoteEvent",
	Interaction = "RemoteEvent",
	Job = "RemoteEvent",
	HUDState = "RemoteEvent",
	Effects = "RemoteEvent",
	SettingsState = "RemoteEvent",
}

local function getFolder(): Instance
	local existing = game:GetService("ReplicatedStorage"):FindFirstChild(FOLDER_NAME)
	if existing then
		return existing
	end
	if game:GetService("RunService"):IsServer() then
		local folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = game:GetService("ReplicatedStorage")
		return folder
	end
	-- client: wait for the server to build it
	return game:GetService("ReplicatedStorage"):WaitForChild(FOLDER_NAME, 30) or game:GetService("ReplicatedStorage"):WaitForChild(FOLDER_NAME)
end

-- SERVER ONLY: builds every remote once, at bootstrap
function Remotes.createServerRemotes()
	assert(game:GetService("RunService"):IsServer(), "Remotes.createServerRemotes is server-only")
	local folder = getFolder()
	for name, className in pairs(DEFINITIONS) do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new(className :: string)
			remote.Name = name
			remote.Parent = folder
		end
	end
end

-- Returns a remote by name, waiting for it on the client
function Remotes.get(name: string): (RemoteEvent | RemoteFunction)?
	local className = DEFINITIONS[name]
	if not className then
		warn("[Neighbours] Unknown remote requested: " .. tostring(name))
		return nil
	end
	local folder = getFolder()
	local remote = folder:WaitForChild(name, 30)
	if not remote then
		warn("[Neighbours] Remote never arrived: " .. name)
		return nil
	end
	return remote :: any
end

function Remotes.getEvent(name: string): RemoteEvent?
	local r = Remotes.get(name)
	if r and r:IsA("RemoteEvent") then
		return r
	end
	return nil
end

function Remotes.getFunction(name: string): RemoteFunction?
	local r = Remotes.get(name)
	if r and r:IsA("RemoteFunction") then
		return r
	end
	return nil
end

return Remotes
]========] },
	{ parent = {"ReplicatedStorage"}, class = "Folder", name = "NeighboursShared", src = nil },
	{ parent = {"ReplicatedStorage","NeighboursShared"}, class = "ModuleScript", name = "WeaponDefinitions", src = [========[
--!strict
-- NEIGHBOURS // Weapon Definitions
-- ModuleScript named "WeaponDefinitions" inside ReplicatedStorage > NeighboursShared (Folder)
-- Every weapon: stats (server-validated), price, ammo, and a procedural model recipe so no
-- external model assets are needed. The WeaponService builds the tool from the recipe.

local WeaponDefinitions = {}

export type WeaponPart = {
	Name: string,
	Shape: string, -- "Block" | "Wedge" | "Cylinder" | "Ball"
	Size: Vector3,
	Offset: CFrame,
	Color: Color3,
	Material: Enum.Material,
}

export type Weapon = {
	Id: string,
	Name: string,
	Category: string, -- "Pistol" | "Revolver" | "Shotgun" | "SMG" | "Rifle" | "Melee"
	Price: number,
	Description: string,
	Slot: string, -- "Primary" | "Secondary" | "Melee"

	-- ranged stats
	Damage: number?,
	Pellets: number?, -- shotguns
	FireRate: number?, -- shots per second
	MagSize: number?,
	ReloadTime: number?,
	Range: number?,
	Spread: number?, -- degrees of cone
	FalloffStart: number?, -- studs where damage falloff begins
	FalloffEnd: number?,
	FalloffMin: number?, -- multiplier at max falloff
	Auto: boolean?,
	HeadshotMultiplier: number?,

	-- melee stats
	MeleeDamage: number?,
	MeleeCooldown: number?,
	MeleeRange: number?,

	-- feel
	Grip: CFrame, -- handle orientation in the right hand
	Recoil: number, -- camera kick
	ModelScale: number,

	Parts: {WeaponPart},
	MuzzleOffset: Vector3, -- local offset on handle where muzzle flash appears
	BarrelColor: Color3,
	BodyColor: Color3,
	AccentColor: Color3,

	SoundFire: string,
	SoundReload: string,
}

local GUNMETAL = Color3.fromRGB(45, 45, 52)
local DARKMETAL = Color3.fromRGB(28, 28, 33)
local WOOD = Color3.fromRGB(112, 74, 44)
local POLY = Color3.fromRGB(60, 62, 68)

local Weapons: {[string]: Weapon} = {}

local function register(weapon: Weapon)
	Weapons[weapon.Id] = weapon
end

---------------------------------------------------------------- PISTOLS
register({
	Id = "pistol_g9", Name = "G9 Compact", Category = "Pistol", Slot = "Secondary",
	Price = 750, Description = "Reliable 9mm sidearm. Cheap, fast, forgiving.",
	Damage = 17, Pellets = 1, FireRate = 4.5, MagSize = 12, ReloadTime = 1.6,
	Range = 220, Spread = 1.4, FalloffStart = 60, FalloffEnd = 150, FalloffMin = 0.55,
	Auto = false, HeadshotMultiplier = 1.8, ModelScale = 1,
	Grip = CFrame.new(0, -0.35, 0) * CFrame.Angles(math.rad(-90), 0, 0),
	Recoil = 1.6, MuzzleOffset = Vector3.new(0, 0.2, -1.1),
	BarrelColor = GUNMETAL, BodyColor = POLY, AccentColor = Color3.fromRGB(200, 200, 205),
	Parts = {
		{Name = "Slide", Shape = "Block", Size = Vector3.new(0.32, 0.34, 1.5), Offset = CFrame.new(0, 0.2, -0.35), Color = GUNMETAL, Material = Enum.Material.Metal},
		{Name = "Frame", Shape = "Block", Size = Vector3.new(0.3, 0.4, 1.1), Offset = CFrame.new(0, -0.12, -0.25), Color = POLY, Material = Enum.Material.SmoothPlastic},
		{Name = "Grip", Shape = "Block", Size = Vector3.new(0.3, 0.72, 0.42), Offset = CFrame.new(0, -0.55, 0.28) * CFrame.Angles(math.rad(15), 0, 0), Color = POLY, Material = Enum.Material.SmoothPlastic},
		{Name = "Barrel", Shape = "Cylinder", Size = Vector3.new(0.14, 0.5, 0.14), Offset = CFrame.new(0, 0.2, -1.15) * CFrame.Angles(math.rad(90), 0, 0), Color = DARKMETAL, Material = Enum.Material.Metal},
	},
	SoundFire = "rbxassetid://181027147", SoundReload = "rbxassetid://16268556",
})

register({
	Id = "pistol_tactical", Name = "VX Tactical", Category = "Pistol", Slot = "Secondary",
	Price = 1650, Description = "Threaded-barrel pistol with a compensator. Flat recoil, clean shots.",
	Damage = 21, Pellets = 1, FireRate = 5, MagSize = 15, ReloadTime = 1.5,
	Range = 240, Spread = 1.0, FalloffStart = 70, FalloffEnd = 170, FalloffMin = 0.6,
	Auto = false, HeadshotMultiplier = 1.9, ModelScale = 1,
	Grip = CFrame.new(0, -0.35, 0) * CFrame.Angles(math.rad(-90), 0, 0),
	Recoil = 1.3, MuzzleOffset = Vector3.new(0, 0.2, -1.4),
	BarrelColor = GUNMETAL, BodyColor = Color3.fromRGB(35, 36, 40), AccentColor = Color3.fromRGB(120, 200, 255),
	Parts = {
		{Name = "Slide", Shape = "Block", Size = Vector3.new(0.34, 0.36, 1.7), Offset = CFrame.new(0, 0.2, -0.45), Color = Color3.fromRGB(35, 36, 40), Material = Enum.Material.Metal},
		{Name = "Frame", Shape = "Block", Size = Vector3.new(0.3, 0.42, 1.2), Offset = CFrame.new(0, -0.12, -0.3), Color = POLY, Material = Enum.Material.SmoothPlastic},
		{Name = "Grip", Shape = "Block", Size = Vector3.new(0.3, 0.75, 0.44), Offset = CFrame.new(0, -0.58, 0.3) * CFrame.Angles(math.rad(15), 0, 0), Color = POLY, Material = Enum.Material.SmoothPlastic},
		{Name = "Compensator", Shape = "Cylinder", Size = Vector3.new(0.18, 0.35, 0.18), Offset = CFrame.new(0, 0.2, -1.4) * CFrame.Angles(math.rad(90), 0, 0), Color = GUNMETAL, Material = Enum.Material.Metal},
		{Name = "Rail", Shape = "Block", Size = Vector3.new(0.2, 0.08, 0.9), Offset = CFrame.new(0, -0.02, -0.6), Color = DARKMETAL, Material = Enum.Material.Metal},
	},
	SoundFire = "rbxassetid://181027147", SoundReload = "rbxassetid://16268556",
})

---------------------------------------------------------------- REVOLVER
register({
	Id = "revolver_magnum", Name = ".44 Longarm", Category = "Revolver", Slot = "Secondary",
	Price = 2900, Description = "Six heavy rounds. Enormous damage, slow to fan, unforgettable sound.",
	Damage = 42, Pellets = 1, FireRate = 1.5, MagSize = 6, ReloadTime = 2.6,
	Range = 260, Spread = 0.9, FalloffStart = 80, FalloffEnd = 200, FalloffMin = 0.65,
	Auto = false, HeadshotMultiplier = 2.0, ModelScale = 1.05,
	Grip = CFrame.new(0, -0.35, 0) * CFrame.Angles(math.rad(-90), 0, 0),
	Recoil = 3.4, MuzzleOffset = Vector3.new(0, 0.22, -1.6),
	BarrelColor = GUNMETAL, BodyColor = WOOD, AccentColor = Color3.fromRGB(220, 220, 225),
	Parts = {
		{Name = "Barrel", Shape = "Block", Size = Vector3.new(0.26, 0.3, 1.7), Offset = CFrame.new(0, 0.22, -0.65), Color = GUNMETAL, Material = Enum.Material.Metal},
		{Name = "Cylinder", Shape = "Cylinder", Size = Vector3.new(0.42, 0.5, 0.42), Offset = CFrame.new(0, 0.2, 0.15) * CFrame.Angles(math.rad(90), 0, 0), Color = DARKMETAL, Material = Enum.Material.Metal},
		{Name = "Frame", Shape = "Block", Size = Vector3.new(0.24, 0.4, 0.6), Offset = CFrame.new(0, 0.05, 0.35), Color = GUNMETAL, Material = Enum.Material.Metal},
		{Name = "Grip", Shape = "Block", Size = Vector3.new(0.28, 0.7, 0.4), Offset = CFrame.new(0, -0.5, 0.5) * CFrame.Angles(math.rad(25), 0, 0), Color = WOOD, Material = Enum.Material.Wood},
		{Name = "Hammer", Shape = "Block", Size = Vector3.new(0.1, 0.25, 0.14), Offset = CFrame.new(0, 0.4, 0.55), Color = DARKMETAL, Material = Enum.Material.Metal},
	},
	SoundFire = "rbxassetid://165937130", SoundReload = "rbxassetid://16268556",
})

---------------------------------------------------------------- SHOTGUNS
register({
	Id = "shotgun_pump", Name = "Blockside Pump", Category = "Shotgun", Slot = "Primary",
	Price = 3400, Description = "Pump-action street sweeper. Devastating inside 20 studs, useless beyond 60.",
	Damage = 13, Pellets = 8, FireRate = 0.9, MagSize = 6, ReloadTime = 2.8,
	Range = 90, Spread = 7.5, FalloffStart = 18, FalloffEnd = 55, FalloffMin = 0.15,
	Auto = false, HeadshotMultiplier = 1.5, ModelScale = 1.1,
	Grip = CFrame.new(0, -0.4, 0) * CFrame.Angles(math.rad(-90), 0, 0),
	Recoil = 4.2, MuzzleOffset = Vector3.new(0, 0.15, -2.2),
	BarrelColor = GUNMETAL, BodyColor = WOOD, AccentColor = WOOD,
	Parts = {
		{Name = "Barrel", Shape = "Cylinder", Size = Vector3.new(0.22, 2.1, 0.22), Offset = CFrame.new(0, 0.18, -1.05) * CFrame.Angles(math.rad(90), 0, 0), Color = GUNMETAL, Material = Enum.Material.Metal},
		{Name = "Tube", Shape = "Cylinder", Size = Vector3.new(0.18, 1.8, 0.18), Offset = CFrame.new(0, -0.05, -0.95) * CFrame.Angles(math.rad(90), 0, 0), Color = DARKMETAL, Material = Enum.Material.Metal},
		{Name = "Receiver", Shape = "Block", Size = Vector3.new(0.34, 0.42, 0.8), Offset = CFrame.new(0, 0.08, 0.25), Color = GUNMETAL, Material = Enum.Material.Metal},
		{Name = "Pump", Shape = "Cylinder", Size = Vector3.new(0.3, 0.7, 0.3), Offset = CFrame.new(0, -0.05, -1.0) * CFrame.Angles(math.rad(90), 0, 0), Color = WOOD, Material = Enum.Material.Wood},
		{Name = "Stock", Shape = "Wedge", Size = Vector3.new(0.3, 0.55, 1.1), Offset = CFrame.new(0, -0.05, 1.0) * CFrame.Angles(math.rad(-8), 0, 0), Color = WOOD, Material = Enum.Material.Wood},
		{Name = "Grip", Shape = "Block", Size = Vector3.new(0.26, 0.5, 0.35), Offset = CFrame.new(0, -0.4, 0.55) * CFrame.Angles(math.rad(20), 0, 0), Color = WOOD, Material = Enum.Material.Wood},
	},
	SoundFire = "rbxassetid://165969964", SoundReload = "rbxassetid://16268556",
})

register({
	Id = "shotgun_auto", Name = "Riot-12", Category = "Shotgun", Slot = "Primary",
	Price = 6200, Description = "Semi-auto tactical shotgun. Faster follow-ups, tighter choke, bigger price tag.",
	Damage = 12, Pellets = 8, FireRate = 1.6, MagSize = 8, ReloadTime = 3.1,
	Range = 100, Spread = 6.0, FalloffStart = 20, FalloffEnd = 60, FalloffMin = 0.18,
	Auto = false, HeadshotMultiplier = 1.5, ModelScale = 1.1,
	Grip = CFrame.new(0, -0.4, 0) * CFrame.Angles(math.rad(-90), 0, 0),
	Recoil = 3.6, MuzzleOffset = Vector3.new(0, 0.15, -2.3),
	BarrelColor = GUNMETAL, BodyColor = Color3.fromRGB(40, 42, 46), AccentColor = Color3.fromRGB(88, 200, 120),
	Parts = {
		{Name = "Barrel", Shape = "Cylinder", Size = Vector3.new(0.22, 2.2, 0.22), Offset = CFrame.new(0, 0.18, -1.1) * CFrame.Angles(math.rad(90), 0, 0), Color = GUNMETAL, Material = Enum.Material.Metal},
		{Name = "Shroud", Shape = "Block", Size = Vector3.new(0.32, 0.36, 1.3), Offset = CFrame.new(0, 0.18, -1.0), Color = Color3.fromRGB(40, 42, 46), Material = Enum.Material.Metal},
		{Name = "Receiver", Shape = "Block", Size = Vector3.new(0.36, 0.46, 0.9), Offset = CFrame.new(0, 0.05, 0.3), Color = Color3.fromRGB(40, 42, 46), Material = Enum.Material.Metal},
		{Name = "Magazine", Shape = "Block", Size = Vector3.new(0.26, 0.6, 0.3), Offset = CFrame.new(0, -0.45, 0.15) * CFrame.Angles(math.rad(8), 0, 0), Color = DARKMETAL, Material = Enum.Material.Metal},
		{Name = "Stock", Shape = "Block", Size = Vector3.new(0.28, 0.4, 1.0), Offset = CFrame.new(0, 0.0, 1.1), Color = POLY, Material = Enum.Material.SmoothPlastic},
		{Name = "Grip", Shape = "Block", Size = Vector3.new(0.26, 0.5, 0.35), Offset = CFrame.new(0, -0.4, 0.6) * CFrame.Angles(math.rad(20), 0, 0), Color = POLY, Material = Enum.Material.SmoothPlastic},
	},
	SoundFire = "rbxassetid://165969964", SoundReload = "rbxassetid://16268556",
})

---------------------------------------------------------------- SMGs
register({
	Id = "smg_micro", Name = "Micro Zip", Category = "SMG", Slot = "Primary",
	Price = 4200, Description = "Machine pistol with a monstrous rate of fire. Sprays wide, shreds close.",
	Damage = 10, Pellets = 1, FireRate = 11, MagSize = 30, ReloadTime = 2.0,
	Range = 160, Spread = 3.4, FalloffStart = 40, FalloffEnd = 120, FalloffMin = 0.4,
	Auto = true, HeadshotMultiplier = 1.5, ModelScale = 1,
	Grip = CFrame.new(0, -0.35, 0) * CFrame.Angles(math.rad(-90), 0, 0),
	Recoil = 0.9, MuzzleOffset = Vector3.new(0, 0.2, -1.2),
	BarrelColor = GUNMETAL, BodyColor = POLY, AccentColor = Color3.fromRGB(255, 196, 37),
	Parts = {
		{Name = "Body", Shape = "Block", Size = Vector3.new(0.3, 0.42, 1.4), Offset = CFrame.new(0, 0.1, -0.3), Color = POLY, Material = Enum.Material.SmoothPlastic},
		{Name = "Barrel", Shape = "Cylinder", Size = Vector3.new(0.14, 0.6, 0.14), Offset = CFrame.new(0, 0.18, -1.2) * CFrame.Angles(math.rad(90), 0, 0), Color = GUNMETAL, Material = Enum.Material.Metal},
		{Name = "Magazine", Shape = "Block", Size = Vector3.new(0.24, 0.9, 0.26), Offset = CFrame.new(0, -0.5, 0.0), Color = DARKMETAL, Material = Enum.Material.Metal},
		{Name = "Grip", Shape = "Block", Size = Vector3.new(0.26, 0.55, 0.34), Offset = CFrame.new(0, -0.35, 0.45) * CFrame.Angles(math.rad(12), 0, 0), Color = POLY, Material = Enum.Material.SmoothPlastic},
		{Name = "Stock", Shape = "Block", Size = Vector3.new(0.2, 0.18, 0.7), Offset = CFrame.new(0, 0.1, 0.85), Color = DARKMETAL, Material = Enum.Material.Metal},
	},
	SoundFire = "rbxassetid://16268482", SoundReload = "rbxassetid://16268556",
})

register({
	Id = "smg_compact", Name = "K9 Compact", Category = "SMG", Slot = "Primary",
	Price = 5600, Description = "Balanced 9mm SMG. Controllable spray, dependable up to mid range.",
	Damage = 12, Pellets = 1, FireRate = 9, MagSize = 32, ReloadTime = 2.2,
	Range = 180, Spread = 2.6, FalloffStart = 50, FalloffEnd = 140, FalloffMin = 0.45,
	Auto = true, HeadshotMultiplier = 1.6, ModelScale = 1.05,
	Grip = CFrame.new(0, -0.35, 0) * CFrame.Angles(math.rad(-90), 0, 0),
	Recoil = 1.0, MuzzleOffset = Vector3.new(0, 0.2, -1.6),
	BarrelColor = GUNMETAL, BodyColor = Color3.fromRGB(50, 52, 58), AccentColor = Color3.fromRGB(120, 200, 255),
	Parts = {
		{Name = "Body", Shape = "Block", Size = Vector3.new(0.32, 0.44, 1.8), Offset = CFrame.new(0, 0.1, -0.4), Color = Color3.fromRGB(50, 52, 58), Material = Enum.Material.Metal},
		{Name = "Barrel", Shape = "Cylinder", Size = Vector3.new(0.14, 0.7, 0.14), Offset = CFrame.new(0, 0.18, -1.55) * CFrame.Angles(math.rad(90), 0, 0), Color = GUNMETAL, Material = Enum.Material.Metal},
		{Name = "Magazine", Shape = "Block", Size = Vector3.new(0.24, 1.0, 0.26), Offset = CFrame.new(0, -0.55, -0.1), Color = DARKMETAL, Material = Enum.Material.Metal},
		{Name = "Grip", Shape = "Block", Size = Vector3.new(0.26, 0.6, 0.34), Offset = CFrame.new(0, -0.38, 0.55) * CFrame.Angles(math.rad(12), 0, 0), Color = POLY, Material = Enum.Material.SmoothPlastic},
		{Name = "Stock", Shape = "Block", Size = Vector3.new(0.22, 0.34, 0.8), Offset = CFrame.new(0, 0.08, 1.0), Color = POLY, Material = Enum.Material.SmoothPlastic},
		{Name = "Sight", Shape = "Block", Size = Vector3.new(0.1, 0.14, 0.3), Offset = CFrame.new(0, 0.4, -0.2), Color = DARKMETAL, Material = Enum.Material.Metal},
	},
	SoundFire = "rbxassetid://16268482", SoundReload = "rbxassetid://16268556",
})

---------------------------------------------------------------- RIFLES
register({
	Id = "rifle_battle", Name = "DMR-7 Battle Rifle", Category = "Rifle", Slot = "Primary",
	Price = 9500, Description = "Hard-hitting semi-auto rifle. Reward for patient aim down the sights.",
	Damage = 34, Pellets = 1, FireRate = 2.4, MagSize = 20, ReloadTime = 2.6,
	Range = 320, Spread = 0.8, FalloffStart = 120, FalloffEnd = 280, FalloffMin = 0.7,
	Auto = false, HeadshotMultiplier = 2.1, ModelScale = 1.15,
	Grip = CFrame.new(0, -0.4, 0) * CFrame.Angles(math.rad(-90), 0, 0),
	Recoil = 2.6, MuzzleOffset = Vector3.new(0, 0.15, -2.4),
	BarrelColor = GUNMETAL, BodyColor = WOOD, AccentColor = GUNMETAL,
	Parts = {
		{Name = "Body", Shape = "Block", Size = Vector3.new(0.3, 0.4, 2.0), Offset = CFrame.new(0, 0.1, -0.5), Color = WOOD, Material = Enum.Material.Wood},
		{Name = "Barrel", Shape = "Cylinder", Size = Vector3.new(0.15, 1.4, 0.15), Offset = CFrame.new(0, 0.15, -2.0) * CFrame.Angles(math.rad(90), 0, 0), Color = GUNMETAL, Material = Enum.Material.Metal},
		{Name = "Receiver", Shape = "Block", Size = Vector3.new(0.32, 0.42, 0.9), Offset = CFrame.new(0, 0.05, 0.5), Color = GUNMETAL, Material = Enum.Material.Metal},
		{Name = "Magazine", Shape = "Block", Size = Vector3.new(0.24, 0.8, 0.3), Offset = CFrame.new(0, -0.45, 0.3) * CFrame.Angles(math.rad(6), 0, 0), Color = DARKMETAL, Material = Enum.Material.Metal},
		{Name = "Stock", Shape = "Block", Size = Vector3.new(0.26, 0.42, 1.0), Offset = CFrame.new(0, 0.0, 1.3), Color = WOOD, Material = Enum.Material.Wood},
		{Name = "Grip", Shape = "Block", Size = Vector3.new(0.24, 0.5, 0.32), Offset = CFrame.new(0, -0.35, 0.85) * CFrame.Angles(math.rad(18), 0, 0), Color = WOOD, Material = Enum.Material.Wood},
	},
	SoundFire = "rbxassetid://165937130", SoundReload = "rbxassetid://16268556",
})

register({
	Id = "rifle_carbine", Name = "MK Carbine", Category = "Rifle", Slot = "Primary",
	Price = 11500, Description = "Full-auto carbine. The most expensive gun in the city, and it shows.",
	Damage = 22, Pellets = 1, FireRate = 6.5, MagSize = 30, ReloadTime = 2.4,
	Range = 300, Spread = 1.6, FalloffStart = 100, FalloffEnd = 240, FalloffMin = 0.6,
	Auto = true, HeadshotMultiplier = 1.9, ModelScale = 1.15,
	Grip = CFrame.new(0, -0.4, 0) * CFrame.Angles(math.rad(-90), 0, 0),
	Recoil = 1.7, MuzzleOffset = Vector3.new(0, 0.15, -2.5),
	BarrelColor = GUNMETAL, BodyColor = Color3.fromRGB(45, 47, 52), AccentColor = Color3.fromRGB(255, 196, 37),
	Parts = {
		{Name = "Body", Shape = "Block", Size = Vector3.new(0.3, 0.42, 2.1), Offset = CFrame.new(0, 0.1, -0.55), Color = Color3.fromRGB(45, 47, 52), Material = Enum.Material.Metal},
		{Name = "Handguard", Shape = "Block", Size = Vector3.new(0.28, 0.3, 1.2), Offset = CFrame.new(0, 0.12, -1.6), Color = DARKMETAL, Material = Enum.Material.Metal},
		{Name = "Barrel", Shape = "Cylinder", Size = Vector3.new(0.13, 1.0, 0.13), Offset = CFrame.new(0, 0.15, -2.3) * CFrame.Angles(math.rad(90), 0, 0), Color = GUNMETAL, Material = Enum.Material.Metal},
		{Name = "Magazine", Shape = "Block", Size = Vector3.new(0.24, 0.9, 0.28), Offset = CFrame.new(0, -0.5, 0.2) * CFrame.Angles(math.rad(8), 0, 0), Color = DARKMETAL, Material = Enum.Material.Metal},
		{Name = "Stock", Shape = "Block", Size = Vector3.new(0.24, 0.4, 1.0), Offset = CFrame.new(0, 0.02, 1.3), Color = POLY, Material = Enum.Material.SmoothPlastic},
		{Name = "Grip", Shape = "Block", Size = Vector3.new(0.24, 0.5, 0.32), Offset = CFrame.new(0, -0.35, 0.8) * CFrame.Angles(math.rad(18), 0, 0), Color = POLY, Material = Enum.Material.SmoothPlastic},
		{Name = "Sight", Shape = "Block", Size = Vector3.new(0.12, 0.18, 0.4), Offset = CFrame.new(0, 0.42, -0.3), Color = DARKMETAL, Material = Enum.Material.Metal},
	},
	SoundFire = "rbxassetid://165937130", SoundReload = "rbxassetid://16268556",
})

---------------------------------------------------------------- MELEE
register({
	Id = "melee_fists", Name = "Fists", Category = "Melee", Slot = "Melee",
	Price = 0, Description = "Free at birth.",
	MeleeDamage = 9, MeleeCooldown = 0.42, MeleeRange = 7.5, ModelScale = 1,
	Grip = CFrame.new(), Recoil = 0, MuzzleOffset = Vector3.zero,
	BarrelColor = GUNMETAL, BodyColor = GUNMETAL, AccentColor = GUNMETAL,
	Parts = {}, SoundFire = "rbxassetid://5947040086", SoundReload = "",
})

register({
	Id = "melee_bat", Name = "Ash Bat", Category = "Melee", Slot = "Melee",
	Price = 500, Description = "A wooden bat with a taped grip. Big knockback, big swings.",
	MeleeDamage = 22, MeleeCooldown = 0.85, MeleeRange = 9.5, ModelScale = 1,
	Grip = CFrame.new(0, -0.3, 0) * CFrame.Angles(math.rad(-90), 0, 0), Recoil = 0, MuzzleOffset = Vector3.zero,
	BarrelColor = GUNMETAL, BodyColor = WOOD, AccentColor = WOOD,
	Parts = {
		{Name = "Bat", Shape = "Cylinder", Size = Vector3.new(0.4, 3.4, 0.4), Offset = CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, 0), Color = WOOD, Material = Enum.Material.Wood},
		{Name = "Tape", Shape = "Cylinder", Size = Vector3.new(0.34, 0.5, 0.34), Offset = CFrame.new(0, -0.9, 0), Color = Color3.fromRGB(35, 35, 38), Material = Enum.Material.Fabric},
	},
	SoundFire = "rbxassetid://5947040086", SoundReload = "",
})

register({
	Id = "melee_knife", Name = "Pocket Steel", Category = "Melee", Slot = "Melee",
	Price = 900, Description = "Fast, quiet, mean. Short range but lightning combos.",
	MeleeDamage = 15, MeleeCooldown = 0.38, MeleeRange = 7.0, ModelScale = 1,
	Grip = CFrame.new(0, -0.3, 0) * CFrame.Angles(math.rad(-90), 0, 0), Recoil = 0, MuzzleOffset = Vector3.zero,
	BarrelColor = GUNMETAL, BodyColor = Color3.fromRGB(30, 30, 34), AccentColor = Color3.fromRGB(200, 205, 210),
	Parts = {
		{Name = "Blade", Shape = "Block", Size = Vector3.new(0.08, 0.9, 0.22), Offset = CFrame.new(0, 0.75, 0), Color = Color3.fromRGB(200, 205, 210), Material = Enum.Material.Metal},
		{Name = "Edge", Shape = "Wedge", Size = Vector3.new(0.08, 0.9, 0.1), Offset = CFrame.new(0, 0.75, -0.14), Color = Color3.fromRGB(230, 235, 240), Material = Enum.Material.Metal},
		{Name = "Handle", Shape = "Block", Size = Vector3.new(0.14, 0.7, 0.2), Offset = CFrame.new(0, -0.2, 0), Color = Color3.fromRGB(30, 30, 34), Material = Enum.Material.SmoothPlastic},
	},
	SoundFire = "rbxassetid://5947040086", SoundReload = "",
})

function WeaponDefinitions.get(id: string): Weapon?
	return Weapons[id]
end

function WeaponDefinitions.getAll(): {Weapon}
	local list: {Weapon} = {}
	for _, weapon in pairs(Weapons) do
		table.insert(list, weapon)
	end
	table.sort(list, function(a, b)
		if a.Category == b.Category then
			return a.Price < b.Price
		end
		return a.Category < b.Category
	end)
	return list
end

function WeaponDefinitions.getByCategory(category: string): {Weapon}
	local list: {Weapon} = {}
	for _, weapon in pairs(Weapons) do
		if weapon.Category == category then
			table.insert(list, weapon)
		end
	end
	table.sort(list, function(a, b) return a.Price < b.Price end)
	return list
end

return WeaponDefinitions
]========] },
	{ parent = {"ReplicatedStorage"}, class = "Folder", name = "NeighboursShared", src = nil },
	{ parent = {"ReplicatedStorage","NeighboursShared"}, class = "ModuleScript", name = "VehicleDefinitions", src = [========[
--!strict
-- NEIGHBOURS // Vehicle Definitions
-- ModuleScript named "VehicleDefinitions" inside ReplicatedStorage > NeighboursShared (Folder)
-- Every vehicle is built procedurally by VehicleService from its recipe: no external models,
-- fully functional raycast-suspension chassis, server-validated ownership.

local VehicleDefinitions = {}

export type Vehicle = {
	Id: string,
	Name: string,
	Class: string, -- "Supercar" | "Luxury"
	Price: number,
	Description: string,
	DefaultColor: Color3,

	-- performance
	TopSpeed: number, -- studs/sec
	Acceleration: number, -- studs/sec^2
	BrakeForce: number,
	Handling: number, -- steering responsiveness multiplier
	SuspensionStiffness: number,
	RideHeight: number,

	-- body recipe (studs)
	Length: number,
	Width: number,
	Height: number,
	Style: "Supercar" | "Luxury" | "SUV",
	WheelRadius: number,
	SeatCount: number,
}

local Vehicles: {[string]: Vehicle} = {}

local function register(vehicle: Vehicle)
	Vehicles[vehicle.Id] = vehicle
end

---------------------------------------------------------------- SUPERCARS
register({
	Id = "chiron", Name = "Blanc Chiron", Class = "Supercar", Price = 1850000,
	Description = "Quad-turbo hypercar. The fastest thing in the city, full stop.",
	DefaultColor = Color3.fromRGB(45, 105, 198),
	TopSpeed = 165, Acceleration = 62, BrakeForce = 130, Handling = 1.15,
	SuspensionStiffness = 26000, RideHeight = 1.5,
	Length = 9.2, Width = 4.4, Height = 2.6, Style = "Supercar",
	WheelRadius = 1.15, SeatCount = 2,
})

register({
	Id = "aventador", Name = "Toro Aventar", Class = "Supercar", Price = 1250000,
	Description = "Naturally-aspirated V12 wedge. Aggressive, loud, unforgettable.",
	DefaultColor = Color3.fromRGB(196, 40, 40),
	TopSpeed = 150, Acceleration = 58, BrakeForce = 120, Handling = 1.2,
	SuspensionStiffness = 24000, RideHeight = 1.4,
	Length = 9.0, Width = 4.4, Height = 2.5, Style = "Supercar",
	WheelRadius = 1.15, SeatCount = 2,
})

register({
	Id = "f488", Name = "Rosso 488", Class = "Supercar", Price = 980000,
	Description = "Twin-turbo mid-engine beauty. Balanced, playful, quick.",
	DefaultColor = Color3.fromRGB(206, 32, 41),
	TopSpeed = 142, Acceleration = 55, BrakeForce = 115, Handling = 1.25,
	SuspensionStiffness = 23000, RideHeight = 1.4,
	Length = 8.8, Width = 4.3, Height = 2.5, Style = "Supercar",
	WheelRadius = 1.1, SeatCount = 2,
})

register({
	Id = "m720", Name = "Veloce 720", Class = "Supercar", Price = 1020000,
	Description = "Lightweight dihedral-door supercar. Gin-sharp turn-in.",
	DefaultColor = Color3.fromRGB(240, 127, 18),
	TopSpeed = 148, Acceleration = 57, BrakeForce = 118, Handling = 1.3,
	SuspensionStiffness = 24000, RideHeight = 1.35,
	Length = 8.9, Width = 4.3, Height = 2.45, Style = "Supercar",
	WheelRadius = 1.1, SeatCount = 2,
})

register({
	Id = "jesko", Name = "Jesko Apex", Class = "Supercar", Price = 2400000,
	Description = "Top shelf. If you own this, everyone in the dealership knows your name.",
	DefaultColor = Color3.fromRGB(240, 240, 245),
	TopSpeed = 175, Acceleration = 66, BrakeForce = 135, Handling = 1.18,
	SuspensionStiffness = 28000, RideHeight = 1.5,
	Length = 9.4, Width = 4.5, Height = 2.6, Style = "Supercar",
	WheelRadius = 1.2, SeatCount = 2,
})

---------------------------------------------------------------- LUXURY
register({
	Id = "cullinan", Name = "Regent Cullan", Class = "Luxury", Price = 890000,
	Description = "Palace on wheels. Whisper-quiet, absurdly heavy, utterly commanding.",
	DefaultColor = Color3.fromRGB(20, 20, 24),
	TopSpeed = 118, Acceleration = 38, BrakeForce = 105, Handling = 0.85,
	SuspensionStiffness = 18000, RideHeight = 2.2,
	Length = 10.4, Width = 4.8, Height = 3.6, Style = "SUV",
	WheelRadius = 1.4, SeatCount = 4,
})

register({
	Id = "gwagon", Name = "Boxen G", Class = "Luxury", Price = 640000,
	Description = "Squared-off luxury off-roader. Goes anywhere, parks badly.",
	DefaultColor = Color3.fromRGB(25, 25, 28),
	TopSpeed = 112, Acceleration = 40, BrakeForce = 100, Handling = 0.9,
	SuspensionStiffness = 19000, RideHeight = 2.3,
	Length = 9.8, Width = 4.7, Height = 3.7, Style = "SUV",
	WheelRadius = 1.4, SeatCount = 4,
})

register({
	Id = "m4", Name = "Coupe M4x", Class = "Luxury", Price = 380000,
	Description = "Track-bred German coupe. The sensible fast option.",
	DefaultColor = Color3.fromRGB(28, 90, 170),
	TopSpeed = 128, Acceleration = 46, BrakeForce = 110, Handling = 1.1,
	SuspensionStiffness = 21000, RideHeight = 1.6,
	Length = 9.0, Width = 4.3, Height = 2.7, Style = "Luxury",
	WheelRadius = 1.2, SeatCount = 4,
})

register({
	Id = "p911", Name = "Neunelfer", Class = "Luxury", Price = 520000,
	Description = "Rear-engine icon. Precision instrument with a luxurious cabin.",
	DefaultColor = Color3.fromRGB(230, 230, 235),
	TopSpeed = 134, Acceleration = 50, BrakeForce = 112, Handling = 1.28,
	SuspensionStiffness = 22000, RideHeight = 1.5,
	Length = 8.8, Width = 4.2, Height = 2.6, Style = "Luxury",
	WheelRadius = 1.15, SeatCount = 2,
})

register({
	Id = "charger", Name = "Cinder Charge", Class = "Luxury", Price = 260000,
	Description = "American muscle. Loud, tire-shredding, gloriously straight-line fast.",
	DefaultColor = Color3.fromRGB(35, 35, 40),
	TopSpeed = 124, Acceleration = 48, BrakeForce = 100, Handling = 0.95,
	SuspensionStiffness = 20000, RideHeight = 1.7,
	Length = 9.6, Width = 4.5, Height = 2.8, Style = "Luxury",
	WheelRadius = 1.25, SeatCount = 4,
})

register({
	Id = "beater", Name = "Rustbucket", Class = "Luxury", Price = 8500,
	Description = "Everyone starts somewhere. It drives. Mostly.",
	DefaultColor = Color3.fromRGB(112, 100, 80),
	TopSpeed = 88, Acceleration = 30, BrakeForce = 85, Handling = 0.9,
	SuspensionStiffness = 16000, RideHeight = 1.9,
	Length = 9.2, Width = 4.4, Height = 2.9, Style = "Luxury",
	WheelRadius = 1.2, SeatCount = 4,
})

function VehicleDefinitions.get(id: string): Vehicle?
	return Vehicles[id]
end

function VehicleDefinitions.getAll(): {Vehicle}
	local list: {Vehicle} = {}
	for _, vehicle in pairs(Vehicles) do
		table.insert(list, vehicle)
	end
	table.sort(list, function(a, b)
		if a.Class == b.Class then
			return a.Price < b.Price
		end
		return a.Class < b.Class
	end)
	return list
end

return VehicleDefinitions
]========] },
	{ parent = {"ReplicatedStorage"}, class = "Folder", name = "NeighboursShared", src = nil },
	{ parent = {"ReplicatedStorage","NeighboursShared"}, class = "ModuleScript", name = "ItemDefinitions", src = [========[
--!strict
-- NEIGHBOURS // Item Definitions
-- ModuleScript named "ItemDefinitions" inside ReplicatedStorage > NeighboursShared (Folder)

local ItemDefinitions = {}

export type Item = {
	Id: string,
	Name: string,
	Type: string, -- "Consumable" | "Armour" | "Ammo" | "Generic"
	Price: number,
	Description: string,
	Icon: string, -- emoji used by the inventory UI
	Heal: number?,
	Armour: number?,
	AmmoAmount: number?,
	Stackable: boolean,
}

local Items: {[string]: Item} = {}

local function register(item: Item)
	Items[item.Id] = item
end

register({ Id = "burger", Name = "Block Burger", Type = "Consumable", Price = 15, Description = "Restores 25 health.", Icon = "🍔", Heal = 25, Stackable = true })
register({ Id = "chicken", Name = "Fried Box", Type = "Consumable", Price = 22, Description = "Restores 40 health.", Icon = "🍗", Heal = 40, Stackable = true })
register({ Id = "energy", Name = "Voltage Can", Type = "Consumable", Price = 30, Description = "Restores 65 health over a few seconds.", Icon = "🥫", Heal = 65, Stackable = true })
register({ Id = "armour_vest", Name = "Armour Vest", Type = "Armour", Price = 450, Description = "Absorbs 50 damage before breaking.", Icon = "🦺", Armour = 50, Stackable = false })
register({ Id = "armour_heavy", Name = "Heavy Plating", Type = "Armour", Price = 1100, Description = "Absorbs 100 damage before breaking.", Icon = "🛡️", Armour = 100, Stackable = false })
register({ Id = "ammo_light", Name = "Light Ammo Box", Type = "Ammo", Price = 180, Description = "Refills 60 rounds for pistols, SMGs and rifles.", Icon = "🧰", AmmoAmount = 60, Stackable = true })
register({ Id = "ammo_shell", Name = "Shell Box", Type = "Ammo", Price = 240, Description = "Refills 24 shotgun shells.", Icon = "🧨", AmmoAmount = 24, Stackable = true })
register({ Id = "phone", Name = "Burner Phone", Type = "Generic", Price = 75, Description = "A cheap phone. Feels important to own.", Icon = "📱", Stackable = false })
register({ Id = "spray", Name = "Spray Can", Type = "Generic", Price = 40, Description = "For marking territory. Or art.", Icon = "🎨", Stackable = true })
register({ Id = "lockpick", Name = "Slim Jim", Type = "Generic", Price = 200, Description = "Definitely just a car tool.", Icon = "🗝️", Stackable = false })

function ItemDefinitions.get(id: string): Item?
	return Items[id]
end

function ItemDefinitions.getAll(): {Item}
	local list: {Item} = {}
	for _, item in pairs(Items) do
		table.insert(list, item)
	end
	table.sort(list, function(a, b) return a.Price < b.Price end)
	return list
end

return ItemDefinitions
]========] },
	{ parent = {"ReplicatedStorage"}, class = "Folder", name = "NeighboursShared", src = nil },
	{ parent = {"ReplicatedStorage","NeighboursShared"}, class = "ModuleScript", name = "ClothingDefinitions", src = [========[
--!strict
-- NEIGHBOURS // Clothing Definitions
-- ModuleScript named "ClothingDefinitions" inside ReplicatedStorage > NeighboursShared (Folder)
-- Clothing and hair are built procedurally (parts/accessories), so everything is colourable
-- and needs no template image assets.

local ClothingDefinitions = {}

export type ClothingItem = {
	Id: string,
	Name: string,
	Type: string, -- "Top" | "Bottom" | "Accessory"
	Price: number,
	Description: string,
	-- procedural recipe, consumed by CharacterService
	Kind: string, -- "Hoodie" | "Tracksuit" | "Tee" | "Jacket" | "Trainers" | "Cap" | "Chain" | "Mask" | "Pants" | "Shorts"
	DefaultColor: Color3,
}

local Clothing: {[string]: ClothingItem} = {}

local function register(item: ClothingItem)
	Clothing[item.Id] = item
end

register({ Id = "top_blackhoodie", Name = "Black Hoodie", Type = "Top", Price = 120, Description = "Standard issue street armour.", Kind = "Hoodie", DefaultColor = Color3.fromRGB(28, 28, 32) })
register({ Id = "top_redhoodie", Name = "Blood Hoodie", Type = "Top", Price = 140, Description = "Be seen. Or don't.", Kind = "Hoodie", DefaultColor = Color3.fromRGB(160, 34, 34) })
register({ Id = "top_whitehoodie", Name = "Clean Hoodie", Type = "Top", Price = 140, Description = "Crisp white, hard to keep clean.", Kind = "Hoodie", DefaultColor = Color3.fromRGB(235, 235, 238) })
register({ Id = "top_tracksuit", Name = "Track Top", Type = "Top", Price = 180, Description = "Full tracksuit energy.", Kind = "Tracksuit", DefaultColor = Color3.fromRGB(30, 80, 170) })
register({ Id = "top_jacket", Name = "Bomber Jacket", Type = "Top", Price = 320, Description = "Heavy bomber with a warm collar.", Kind = "Jacket", DefaultColor = Color3.fromRGB(70, 60, 50) })
register({ Id = "top_tee", Name = "Plain Tee", Type = "Top", Price = 40, Description = "Simple cotton tee.", Kind = "Tee", DefaultColor = Color3.fromRGB(220, 220, 225) })
register({ Id = "bottom_tracksuit", Name = "Track Bottoms", Type = "Bottom", Price = 120, Description = "Matching track bottoms.", Kind = "Pants", DefaultColor = Color3.fromRGB(30, 80, 170) })
register({ Id = "bottom_jeans", Name = "Dark Jeans", Type = "Bottom", Price = 90, Description = "Straight-leg denim.", Kind = "Pants", DefaultColor = Color3.fromRGB(40, 45, 60) })
register({ Id = "bottom_cargo", Name = "Cargo Pants", Type = "Bottom", Price = 130, Description = "Pockets for days.", Kind = "Pants", DefaultColor = Color3.fromRGB(90, 85, 70) })
register({ Id = "bottom_shorts", Name = "Court Shorts", Type = "Bottom", Price = 60, Description = "Show off the calves.", Kind = "Shorts", DefaultColor = Color3.fromRGB(35, 35, 40) })
register({ Id = "shoes_trainers", Name = "Crisp Trainers", Type = "Accessory", Price = 220, Description = "Fresh out the box.", Kind = "Trainers", DefaultColor = Color3.fromRGB(245, 245, 248) })
register({ Id = "acc_cap", Name = "Snapback", Type = "Accessory", Price = 90, Description = "Worn straight, obviously.", Kind = "Cap", DefaultColor = Color3.fromRGB(25, 25, 28) })
register({ Id = "acc_chain", Name = "Gold Chain", Type = "Accessory", Price = 750, Description = "Heavy is the neck that wears the crown.", Kind = "Chain", DefaultColor = Color3.fromRGB(212, 175, 55) })
register({ Id = "acc_mask", Name = "Ski Mask", Type = "Accessory", Price = 150, Description = "It's cold out. That's all.", Kind = "Mask", DefaultColor = Color3.fromRGB(20, 20, 22) })

-- Barber options
ClothingDefinitions.Hairstyles = {
	{ Id = "hair_buzz", Name = "Buzz Cut", Price = 30 },
	{ Id = "hair_afro", Name = "Afro", Price = 60 },
	{ Id = "hair_fade", Name = "Waves + Fade", Price = 80 },
	{ Id = "hair_dreads", Name = "Dreads", Price = 100 },
	{ Id = "hair_bald", Name = "Clean Shave", Price = 10 },
}

ClothingDefinitions.HairColors = {
	{ Name = "Black", Color = Color3.fromRGB(25, 20, 18) },
	{ Name = "Dark Brown", Color = Color3.fromRGB(60, 42, 30) },
	{ Name = "Blonde", Color = Color3.fromRGB(220, 190, 120) },
	{ Name = "Ginger", Color = Color3.fromRGB(180, 90, 40) },
	{ Name = "Grey", Color = Color3.fromRGB(160, 160, 165) },
	{ Name = "Blue", Color = Color3.fromRGB(50, 110, 220) },
	{ Name = "Red", Color = Color3.fromRGB(200, 50, 50) },
	{ Name = "Green", Color = Color3.fromRGB(60, 180, 90) },
}

ClothingDefinitions.SkinTones = {
	{ Name = "Porcelain", Color = Color3.fromRGB(255, 226, 205) },
	{ Name = "Light", Color = Color3.fromRGB(238, 205, 178) },
	{ Name = "Tan", Color = Color3.fromRGB(210, 170, 130) },
	{ Name = "Brown", Color = Color3.fromRGB(160, 115, 80) },
	{ Name = "Deep", Color = Color3.fromRGB(110, 75, 50) },
	{ Name = "Ebony", Color = Color3.fromRGB(70, 48, 34) },
}

function ClothingDefinitions.get(id: string): ClothingItem?
	return Clothing[id]
end

function ClothingDefinitions.getAll(): {ClothingItem}
	local list: {ClothingItem} = {}
	for _, item in pairs(Clothing) do
		table.insert(list, item)
	end
	table.sort(list, function(a, b) return a.Price < b.Price end)
	return list
end

function ClothingDefinitions.getHair(id: string): (any?)
	for _, hair in ipairs(ClothingDefinitions.Hairstyles) do
		if hair.Id == id then
			return hair
		end
	end
	return nil
end

return ClothingDefinitions
]========] },
	{ parent = {"ReplicatedStorage"}, class = "Folder", name = "NeighboursShared", src = nil },
	{ parent = {"ReplicatedStorage","NeighboursShared"}, class = "ModuleScript", name = "SoundIds", src = [========[
--!strict
-- NEIGHBOURS // Sound Ids
-- ModuleScript named "SoundIds" inside ReplicatedStorage > NeighboursShared (Folder)
-- Central sound table: swap any id here without touching system code.
-- Weapon-specific ids live in WeaponDefinitions; these are the shared gameplay sounds.

local SoundIds = {
	PunchHit = "rbxassetid://5947040086",
	PunchSwing = "rbxassetid://378827981",
	Block = "rbxassetid://9118823101",
	Dodge = "rbxassetid://12222216",
	Knockdown = "rbxassetid://5801257793",
	GetUp = "rbxassetid://5801257793",
	Cash = "rbxassetid://131886985",
	CashRegister = "rbxassetid://182765513",
	Error = "rbxassetid://654342473",
	Notify = "rbxassetid://6895079853",
	EngineLoop = "rbxassetid://9126023063",
	VehicleEnter = "rbxassetid://5945384168",
	VehicleExit = "rbxassetid://5945384168",
	VehicleLock = "rbxassetid://9113085667",
	ClothEquip = "rbxassetid://4597232586",
	Headshot = "rbxassetid://3779167738",
	Hitmarker = "rbxassetid://6895079853",
	MenuOpen = "rbxassetid://6895079853",
	MenuClick = "rbxassetid://6895079853",
	Purchase = "rbxassetid://131886985",
	JobComplete = "rbxassetid://131886985",
	Heartbeat = "rbxassetid://9046898588",
	Bodyfall = "rbxassetid://5801257793",
}

return SoundIds
]========] },
	{ parent = {"ServerScriptService"}, class = "Script", name = "NeighboursServer", src = [========[
--!strict
-- NEIGHBOURS // Server Bootstrap
-- Script named "NeighboursServer" placed directly in ServerScriptService.
-- All service ModuleScripts below are children of this Script.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))

Remotes.createServerRemotes()

local script = script :: Instance & {NeighboursServerModules: Folder}
local Modules = script:WaitForChild("NeighboursServerModules")

local serviceNames = {
	"DataService",
	"EconomyService",
	"RagdollService",
	"CombatService",
	"InventoryService",
	"WeaponService",
	"VehicleService",
	"DealershipService",
	"CharacterService",
	"ShopService",
	"JobService",
	"InteractionService",
	"SafeZoneService",
	"MapService",
}

local started: {[string]: any} = {}

for _, name in ipairs(serviceNames) do
	local module = Modules:WaitForChild(name)
	local service = require(module)
	started[name] = service
	print("[Neighbours] Loaded service: " .. name)
end

-- Dependency wiring
local DataService = started["DataService"]
for _, name in ipairs(serviceNames) do
	local service = started[name]
	if type(service) == "table" and service.wire then
		service.wire(DataService, started)
	end
end

for _, name in ipairs(serviceNames) do
	local service = started[name]
	if type(service) == "table" and service.start then
		task.spawn(function()
			local ok, err = pcall(function()
				service:start()
			end)
			if not ok then
				warn("[Neighbours] Service failed to start: " .. name .. " - " .. tostring(err))
			end
		end)
	end
end

print("[Neighbours] All services started.")
]========] },
	{ parent = {"ServerScriptService","NeighboursServer"}, class = "Folder", name = "NeighboursServerModules", src = nil },
	{ parent = {"ServerScriptService","NeighboursServer","NeighboursServerModules"}, class = "ModuleScript", name = "DataService", src = [========[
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
]========] },
	{ parent = {"ServerScriptService","NeighboursServer"}, class = "Folder", name = "NeighboursServerModules", src = nil },
	{ parent = {"ServerScriptService","NeighboursServer","NeighboursServerModules"}, class = "ModuleScript", name = "EconomyService", src = [========[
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
]========] },
	{ parent = {"ServerScriptService","NeighboursServer"}, class = "Folder", name = "NeighboursServerModules", src = nil },
	{ parent = {"ServerScriptService","NeighboursServer","NeighboursServerModules"}, class = "ModuleScript", name = "RagdollService", src = [========[
--!strict
-- NEIGHBOURS // RagdollService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Server-side ragdoll knockdowns: swaps Motor6Ds for BallSocketConstraints so every client
-- sees the same physical ragdoll, then restores the rig for a get-up.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Util = require(Shared:WaitForChild("Util"))

local RagdollService = {}

local ragdolled: {[Model]: boolean} = {}
local activeCounts: {[Model]: number} = {}

local R15_JOINTS = {
	{ Motor = "RightShoulder", Attachment0 = "RightShoulderRigAttachment", Attachment1 = "RightUpperArmRigAttachment" },
	{ Motor = "LeftShoulder", Attachment0 = "LeftShoulderRigAttachment", Attachment1 = "LeftUpperArmRigAttachment" },
	{ Motor = "RightHip", Attachment0 = "RightHipRigAttachment", Attachment1 = "RightUpperLegRigAttachment" },
	{ Motor = "LeftHip", Attachment0 = "LeftHipRigAttachment", Attachment1 = "LeftUpperLegRigAttachment" },
	{ Motor = "Neck", Attachment0 = "NeckRigAttachment", Attachment1 = "HeadRigAttachment" },
	{ Motor = "Waist", Attachment0 = "WaistRigAttachment", Attachment1 = "UpperTorsoRigAttachment" },
	{ Motor = "RightElbow", Attachment0 = "RightElbowRigAttachment", Attachment1 = "RightLowerArmRigAttachment" },
	{ Motor = "LeftElbow", Attachment0 = "LeftElbowRigAttachment", Attachment1 = "LeftLowerArmRigAttachment" },
	{ Motor = "RightKnee", Attachment0 = "RightKneeRigAttachment", Attachment1 = "RightLowerLegRigAttachment" },
	{ Motor = "LeftKnee", Attachment0 = "LeftKneeRigAttachment", Attachment1 = "LeftLowerLegRigAttachment" },
}

local function setupBallSockets(character: Model): {Constraint}
	local constraints: {Constraint} = {}
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return constraints
	end

	-- NoCollisionConstraints between limbs and torso so the ragdoll doesn't explode
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") then
			for _, other in ipairs(character:GetChildren()) do
				if other:IsA("BasePart") and other ~= part then
					local nocollide = Instance.new("NoCollisionConstraint")
					nocollide.Part0 = part
					nocollide.Part1 = other
					nocollide.Parent = character
					table.insert(constraints, nocollide)
				end
			end
		end
	end

	local isR15 = humanoid.RigType == Enum.HumanoidRigType.R15
	if isR15 then
		for _, joint in ipairs(R15_JOINTS) do
			local motor = character:FindFirstChild(joint.Motor, true)
			-- rig attachments live on the limbs/torso, not on the Motor6D
			local a0 = character:FindFirstChild(joint.Attachment0, true)
			local a1 = character:FindFirstChild(joint.Attachment1, true)
			if motor and motor:IsA("Motor6D") and a0 and a1 and a0:IsA("Attachment") and a1:IsA("Attachment") then
				local socket = Instance.new("BallSocketConstraint")
				socket.Attachment0 = a0
				socket.Attachment1 = a1
				socket.LimitsEnabled = true
				socket.TwistLimitsEnabled = true
				socket.Parent = motor.Parent
				motor.Enabled = false
				socket.Name = "NeighboursRagdollSocket"
				table.insert(constraints, socket)
			end
		end
	else
		for _, motor in ipairs(character:GetDescendants()) do
			if motor:IsA("Motor6D") then
				local a0 = Instance.new("Attachment")
				local a1 = Instance.new("Attachment")
				a0.CFrame = motor.C0
				a1.CFrame = motor.C1
				a0.Parent = motor.Part0
				a1.Parent = motor.Part1
				local socket = Instance.new("BallSocketConstraint")
				socket.Attachment0 = a0
				socket.Attachment1 = a1
				socket.LimitsEnabled = true
				socket.TwistLimitsEnabled = true
				socket.Parent = character
				socket.Name = "NeighboursRagdollSocket"
				motor.Enabled = false
				table.insert(constraints, socket)
				table.insert(constraints, a0)
				table.insert(constraints, a1)
			end
		end
	end
	return constraints
end

function RagdollService.isRagdolled(character: Model): boolean
	return ragdolled[character] == true
end

-- Ragdoll for `duration` seconds, then get up. Refreshes if already down.
function RagdollService.knockdown(character: Model, duration: number)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	activeCounts[character] = (activeCounts[character] or 0) + 1
	ragdolled[character] = true
	character:SetAttribute("Ragdolled", true)

	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
	humanoid.AutoRotate = false

	local constraints = setupBallSockets(character)

	task.delay(duration, function()
		activeCounts[character] = (activeCounts[character] or 1) - 1
		if (activeCounts[character] or 0) > 0 then
			return -- still being knocked down by a newer hit
		end
		activeCounts[character] = nil
		ragdolled[character] = nil

		if not character.Parent or humanoid.Health <= 0 then
			return
		end

		for _, constraint in ipairs(constraints) do
			constraint:Destroy()
		end

		for _, motor in ipairs(character:GetDescendants()) do
			if motor:IsA("Motor6D") then
				motor.Enabled = true
			end
		end

		humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		humanoid.AutoRotate = true
		character:SetAttribute("Ragdolled", false)
		character:SetAttribute("GetUpProtect", true)
		task.delay(1.0, function()
			character:SetAttribute("GetUpProtect", false)
		end)
	end)
end

function RagdollService.start()
	Players.PlayerRemoving:Connect(function(player)
		if player.Character then
			ragdolled[player.Character] = nil
			activeCounts[player.Character] = nil
		end
	end)
end

return RagdollService
]========] },
	{ parent = {"ServerScriptService","NeighboursServer"}, class = "Folder", name = "NeighboursServerModules", src = nil },
	{ parent = {"ServerScriptService","NeighboursServer","NeighboursServerModules"}, class = "ModuleScript", name = "CombatService", src = [========[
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
]========] },
	{ parent = {"ServerScriptService","NeighboursServer"}, class = "Folder", name = "NeighboursServerModules", src = nil },
	{ parent = {"ServerScriptService","NeighboursServer","NeighboursServerModules"}, class = "ModuleScript", name = "InventoryService", src = [========[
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
]========] },
	{ parent = {"ServerScriptService","NeighboursServer"}, class = "Folder", name = "NeighboursServerModules", src = nil },
	{ parent = {"ServerScriptService","NeighboursServer","NeighboursServerModules"}, class = "ModuleScript", name = "WeaponService", src = [========[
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
]========] },
	{ parent = {"ServerScriptService","NeighboursServer"}, class = "Folder", name = "NeighboursServerModules", src = nil },
	{ parent = {"ServerScriptService","NeighboursServer","NeighboursServerModules"}, class = "ModuleScript", name = "VehicleService", src = [========[
--!strict
-- NEIGHBOURS // VehicleService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Builds fully functional vehicles procedurally from VehicleDefinitions recipes:
-- real chassis physics (spring suspension, motor wheels, steering servos), a central
-- server drive loop, ownership locking, paint and spawn/despawn management.
-- No external models are used anywhere.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))
local VehicleDefinitions = require(Shared:WaitForChild("VehicleDefinitions"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))

local VehicleService = {}

local DataServiceModule: any = nil

local VehicleRemote: RemoteEvent
local VehicleStateRemote: RemoteEvent

type WheelAssembly = {
	Mount: BasePart,
	Suspension: BasePart,
	Knuckle: BasePart?,
	Wheel: BasePart,
	DriveMotor: HingeConstraint?,
	SteerServo: HingeConstraint?,
	IsFront: boolean,
}

type VehicleData = {
	Model: Model,
	Owner: Player,
	Def: any,
	Seat: VehicleSeat,
	Body: BasePart,
	Wheels: {WheelAssembly},
	CurrentSpeed: number,
	Headlights: {BasePart},
	BrakeLights: {BasePart},
	HeadlightsOn: boolean,
	EngineSound: Sound?,
	Unlocked: boolean,
	LastNetworkOwner: Player?,
	OccupantChanged: RBXScriptConnection?,
}

local activeVehicles: {[Model]: VehicleData} = {}
local playerVehicleCount: {[Player]: number} = {}

-- ================================================================ construction helpers

local function newPart(props: {[string]: any}, className: string?): BasePart
	local part = Instance.new(className or "Part") :: BasePart
	part.Anchored = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props) do
		(part :: any)[key] = value
	end
	return part
end

local function makeWheel(definition: any, position: CFrame, isFront: boolean, parent: Instance): WheelAssembly
	local radius = definition.WheelRadius
	local width = math.max(0.55, radius * 0.55)

	local mount = newPart({
		Name = "WheelMount",
		Size = Vector3.new(0.4, 0.4, 0.4),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CFrame = position,
		Parent = parent,
	})

	local suspension = newPart({
		Name = "Suspension",
		Size = Vector3.new(0.3, 0.3, 0.3),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CFrame = position,
		Parent = parent,
	})

	-- prismatic joint: suspension slides vertically on the mount.
	-- Attachments are co-located at rest (offset 0), travel: drop 0.35 / rise 0.15
	local attach0 = Instance.new("Attachment")
	attach0.Position = Vector3.zero
	attach0.Parent = mount
	local attach1 = Instance.new("Attachment")
	attach1.Position = Vector3.zero
	attach1.Parent = suspension

	local prismatic = Instance.new("PrismaticConstraint")
	prismatic.Attachment0 = attach0
	prismatic.Attachment1 = attach1
	prismatic.Axis = Vector3.yAxis
	prismatic.LimitsEnabled = true
	prismatic.LowerLimit = -0.35
	prismatic.UpperLimit = 0.15
	prismatic.Parent = mount

	local springAttach0 = Instance.new("Attachment")
	springAttach0.Position = Vector3.new(0, 0.3, 0)
	springAttach0.Parent = mount
	local springAttach1 = Instance.new("Attachment")
	springAttach1.Parent = suspension

	local spring = Instance.new("SpringConstraint")
	spring.Attachment0 = springAttach0
	spring.Attachment1 = springAttach1
	spring.FreeLength = 0.3
	spring.Stiffness = definition.SuspensionStiffness
	spring.Damping = definition.SuspensionStiffness / 8
	spring.MaxForce = 1e6
	spring.Parent = mount

	local knuckle: BasePart? = nil
	local steerServo: HingeConstraint? = nil
	local wheelHost = suspension

	if isFront then
		knuckle = newPart({
			Name = "Knuckle",
			Size = Vector3.new(0.25, 0.25, 0.25),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CFrame = position,
			Parent = parent,
		})
		local steer0 = Instance.new("Attachment")
		steer0.Axis = Vector3.yAxis
		steer0.Parent = suspension
		local steer1 = Instance.new("Attachment")
		steer1.Axis = Vector3.yAxis
		steer1.Parent = knuckle :: BasePart

		local servo = Instance.new("HingeConstraint")
		servo.Attachment0 = steer0
		servo.Attachment1 = steer1
		servo.ActuatorType = Enum.ActuatorType.Servo
		servo.ServoMaxTorque = 1e7
		servo.AngularSpeed = 10
		servo.TargetAngle = 0
		servo.Parent = suspension
		steerServo = servo
		wheelHost = knuckle :: BasePart
	end

	local wheel = newPart({
		Name = "Wheel",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(width, radius * 2, radius * 2),
		Color = Color3.fromRGB(20, 20, 20),
		Material = Enum.Material.SmoothPlastic,
		CFrame = position,
		CustomPhysicalProperties = PhysicalProperties.new(0.7, 1.6, 0.2, 1, 1),
		Parent = parent,
	})

	-- rim detail
	local rim = newPart({
		Name = "Rim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(width + 0.06, radius * 1.1, radius * 1.1),
		Color = Color3.fromRGB(190, 190, 200),
		Material = Enum.Material.Metal,
		CanCollide = false,
		CanQuery = false,
		Massless = true,
		CFrame = (wheel :: BasePart).CFrame,
		Parent = parent,
	})
	local rimWeld = Instance.new("WeldConstraint")
	rimWeld.Part0 = wheel :: BasePart
	rimWeld.Part1 = rim
	rimWeld.Parent = wheel

	local hinge0 = Instance.new("Attachment")
	hinge0.Axis = Vector3.xAxis
	hinge0.Parent = wheelHost
	local hinge1 = Instance.new("Attachment")
	hinge1.Axis = Vector3.xAxis
	hinge1.Parent = wheel :: BasePart

	local driveMotor: HingeConstraint? = nil
	if not isFront or definition.Style == "Supercar" then
		local motor = Instance.new("HingeConstraint")
		motor.Attachment0 = hinge0
		motor.Attachment1 = hinge1
		motor.ActuatorType = Enum.ActuatorType.Motor
		motor.MotorMaxTorque = 60000
		motor.AngularVelocity = 0
		motor.Parent = wheelHost
		driveMotor = motor
	else
		local freeSpin = Instance.new("HingeConstraint")
		freeSpin.Attachment0 = hinge0
		freeSpin.Attachment1 = hinge1
		freeSpin.ActuatorType = Enum.ActuatorType.None
		freeSpin.Parent = wheelHost
		driveMotor = nil
	end

	return {
		Mount = mount,
		Suspension = suspension,
		Knuckle = knuckle,
		Wheel = wheel :: BasePart,
		DriveMotor = driveMotor,
		SteerServo = steerServo,
		IsFront = isFront,
	}
end

-- ================================================================ visual body

local function buildBody(definition: any, model: Model, color: Color3): (BasePart, {BasePart}, {BasePart}, {BasePart})
	local paintable: {BasePart} = {}
	local headlights: {BasePart} = {}
	local brakeLights: {BasePart} = {}

	local length = definition.Length
	local width = definition.Width
	local height = definition.Height

	local bodyHeight = definition.Style == "SUV" and height * 0.5 or height * 0.42
	local body = newPart({
		Name = "Body",
		Size = Vector3.new(width, bodyHeight, length),
		Color = color,
		Material = Enum.Material.Metal,
		CanCollide = true,
		CustomPhysicalProperties = PhysicalProperties.new(0.5, 0.3, 0.3, 1, 1),
		Parent = model,
	})
	body:SetAttribute("Paintable", true)
	table.insert(paintable, body)

	local cabinLength = definition.Style == "SUV" and length * 0.55 or length * 0.38
	local cabinHeight = height - bodyHeight - 0.15
	local cabinZ = definition.Style == "Supercar" and length * 0.08 or length * 0.05
	local cabin = newPart({
		Name = "Cabin",
		Size = Vector3.new(width * 0.86, math.max(cabinHeight, 0.8), cabinLength),
		Color = color,
		Material = Enum.Material.Metal,
		CanCollide = true,
		CFrame = body.CFrame * CFrame.new(0, bodyHeight / 2 + math.max(cabinHeight, 0.8) / 2, cabinZ),
		CustomPhysicalProperties = PhysicalProperties.new(0.5, 0.3, 0.3, 1, 1),
		Parent = model,
	})
	cabin:SetAttribute("Paintable", true)
	table.insert(paintable, cabin)

	-- glass
	local glass = newPart({
		Name = "Windshield",
		Size = Vector3.new(width * 0.8, math.max(cabinHeight, 0.8) * 0.7, cabinLength * 0.92),
		Color = Color3.fromRGB(120, 170, 200),
		Material = Enum.Material.Glass,
		Transparency = 0.45,
		CanCollide = false,
		CanQuery = false,
		Massless = true,
		CFrame = cabin.CFrame * CFrame.new(0, 0.05, 0),
		Parent = model,
	})
	local glassWeld = Instance.new("WeldConstraint")
	glassWeld.Part0 = cabin
	glassWeld.Part1 = glass
	glassWeld.Parent = cabin

	-- hood wedge for supercars
	if definition.Style == "Supercar" then
		local hood = newPart({
			Name = "Hood",
			Size = Vector3.new(width * 0.94, bodyHeight * 0.75, length * 0.3),
			Color = color,
			Material = Enum.Material.Metal,
			CanCollide = true,
			CFrame = body.CFrame * CFrame.new(0, -bodyHeight * 0.1, -length * 0.42) * CFrame.Angles(math.rad(180), 0, 0),
			Parent = model,
		}, "WedgePart")
		hood:SetAttribute("Paintable", true)
		table.insert(paintable, hood)

		local spoiler = newPart({
			Name = "Spoiler",
			Size = Vector3.new(width * 0.9, 0.15, 0.6),
			Color = Color3.fromRGB(25, 25, 28),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Massless = true,
			CFrame = body.CFrame * CFrame.new(0, bodyHeight * 0.9, length * 0.48),
			Parent = model,
		})
		local spoilerWeld = Instance.new("WeldConstraint")
		spoilerWeld.Part0 = body
		spoilerWeld.Part1 = spoiler
		spoilerWeld.Parent = body
	end

	-- lights
	for side = -1, 1, 2 do
		local head = newPart({
			Name = "Headlight",
			Size = Vector3.new(width * 0.18, 0.22, 0.15),
			Color = Color3.fromRGB(255, 245, 200),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Massless = true,
			CFrame = body.CFrame * CFrame.new(side * width * 0.32, bodyHeight * 0.1, -length / 2 - 0.05),
			Parent = model,
		})
		local light = Instance.new("SpotLight")
		light.Angle = 60
		light.Brightness = 0
		light.Range = 45
		light.Face = Enum.NormalId.Front
		light.Parent = head
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = head
		weld.Parent = body
		table.insert(headlights, head)

		local brake = newPart({
			Name = "BrakeLight",
			Size = Vector3.new(width * 0.18, 0.22, 0.15),
			Color = Color3.fromRGB(120, 20, 20),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Massless = true,
			CFrame = body.CFrame * CFrame.new(side * width * 0.32, bodyHeight * 0.1, length / 2 + 0.05),
			Parent = model,
		})
		local brakeWeld = Instance.new("WeldConstraint")
		brakeWeld.Part0 = body
		brakeWeld.Part1 = brake
		brakeWeld.Parent = body
		table.insert(brakeLights, brake)
	end

	return body, paintable, headlights, brakeLights
end

-- ================================================================ spawning

function VehicleService.buildVisualModel(definition: any, color: Color3): Model
	-- static display model for the dealership (anchored, no physics)
	local model = Instance.new("Model")
	model.Name = definition.Name .. "Display"

	local body, paintable, headlights, brakeLights = buildBody(definition, model, color)
	body.Anchored = true
	body.CanCollide = false
	for _, part in ipairs(paintable) do
		part.Anchored = true
		part.CanCollide = false
	end
	model.PrimaryPart = body
	return model
end

function VehicleService.spawnVehicle(player: Player, vehicleId: string, spawnCFrame: CFrame): Model?
	local definition = VehicleDefinitions.get(vehicleId)
	if not definition then
		return nil
	end

	local model = Instance.new("Model")
	model.Name = definition.Name .. "_" .. player.Name

	local profile = DataServiceModule.getProfile(player)
	local color = definition.DefaultColor
	if profile and profile.VehicleColors[vehicleId] then
		local c = profile.VehicleColors[vehicleId]
		color = Color3.fromRGB(c[1], c[2], c[3])
	end

	local body, paintable, headlights, brakeLights = buildBody(definition, model, color)

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriverSeat"
	seat.Size = Vector3.new(1.6, 0.4, 1.6)
	seat.Color = Color3.fromRGB(30, 30, 34)
	seat.Material = Enum.Material.Fabric
	seat.MaxSpeed = 0 -- we drive via constraints, not the seat's built-in motor
	seat.Torque = 0
	seat.TurnSpeed = 0
	seat.HeadsUpDisplay = false
	seat.Disabled = false
	seat.Anchored = false
	seat.CanCollide = false
	seat.CFrame = body.CFrame * CFrame.new(-definition.Width * 0.12, 0.2, -definition.Length * 0.05)
	seat.Parent = model
	local seatWeld = Instance.new("WeldConstraint")
	seatWeld.Part0 = body
	seatWeld.Part1 = seat
	seatWeld.Parent = body

	-- wheels
	local wheels: {WheelAssembly} = {}
	local halfL = definition.Length / 2 - definition.WheelRadius * 0.9
	local halfW = definition.Width / 2 + 0.15
	local baseY = -definition.Height * 0.28
	for _, corner in ipairs({
		{ front = true, side = -1, z = -halfL },
		{ front = true, side = 1, z = -halfL },
		{ front = false, side = -1, z = halfL },
		{ front = false, side = 1, z = halfL },
	}) do
		local pos = body.CFrame * CFrame.new(corner.side * halfW, baseY, corner.z)
		local assembly = makeWheel(definition, pos, corner.front, model)
		local bodyWeld = Instance.new("WeldConstraint")
		bodyWeld.Part0 = body
		bodyWeld.Part1 = assembly.Mount
		bodyWeld.Parent = body
		table.insert(wheels, assembly)
	end

	model.PrimaryPart = body

	-- engine sound
	local engineSound = Instance.new("Sound")
	engineSound.Name = "Engine"
	engineSound.SoundId = SoundIds.EngineLoop
	engineSound.Looped = true
	engineSound.Volume = 0
	engineSound.RollOffMaxDistance = 120
	engineSound.Parent = body

	-- ownership + lock attributes
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("OwnerName", player.Name)
	model:SetAttribute("VehicleId", vehicleId)
	model:SetAttribute("Unlocked", not Config.Vehicles.LockDefault)
	model:SetAttribute("IsVehicle", true)

	-- flip prompt
	local flipPrompt = Instance.new("ProximityPrompt")
	flipPrompt.Name = "FlipPrompt"
	flipPrompt.ActionText = "Flip"
	flipPrompt.ObjectText = definition.Name
	flipPrompt.MaxActivationDistance = 12
	flipPrompt.Enabled = false
	flipPrompt.HoldDuration = 0.5
	flipPrompt.RequiresLineOfSight = false
	flipPrompt.Parent = body
	flipPrompt.Triggered:Connect(function(who)
		if who == player or model:GetAttribute("Unlocked") then
			local look = body.CFrame.LookVector
			local flatLook = Vector3.new(look.X, 0, look.Z)
			if flatLook.Magnitude < 0.05 then
				flatLook = Vector3.zAxis
			end
			body.CFrame = CFrame.lookAt(body.Position + Vector3.new(0, 3, 0), body.Position + flatLook.Unit * 10)
			body.AssemblyLinearVelocity = Vector3.zero
			body.AssemblyAngularVelocity = Vector3.zero
		end
	end)

	model.Parent = workspace
	body.CFrame = spawnCFrame

	-- register and start managing
	local data: VehicleData = {
		Model = model,
		Owner = player,
		Def = definition,
		Seat = seat,
		Body = body,
		Wheels = wheels,
		CurrentSpeed = 0,
		Headlights = headlights,
		BrakeLights = brakeLights,
		HeadlightsOn = false,
		EngineSound = engineSound,
		Unlocked = model:GetAttribute("Unlocked") :: boolean,
		LastNetworkOwner = nil,
		OccupantChanged = nil,
	}
	activeVehicles[model] = data

	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occupant = seat.Occupant
		if occupant then
			local occupantPlayer = Players:GetPlayerFromCharacter(occupant.Parent)
			if occupantPlayer and occupantPlayer ~= player and not model:GetAttribute("Unlocked") then
				occupant.Jump = true
				task.wait(0.1)
				occupant.Jump = true
				local hud = Remotes.getEvent("HUDState")
				if occupantPlayer and hud then
					hud:FireClient(occupantPlayer, "Notify", "This vehicle is locked", "error")
				end
			end
		end
	end)

	model.Destroying:Connect(function()
		local data = activeVehicles[model]
		if data and data.OccupantChanged then
			data.OccupantChanged:Disconnect()
		end
		activeVehicles[model] = nil
	end)

	return model
end

function VehicleService.despawnVehicle(model: Model)
	if activeVehicles[model] then
		model:Destroy()
	end
end

function VehicleService.getOwnedVehicleModels(player: Player): {Model}
	local list: {Model} = {}
	for model, data in pairs(activeVehicles) do
		if data.Owner == player then
			table.insert(list, model)
		end
	end
	return list
end

function VehicleService.countSpawned(player: Player): number
	return playerVehicleCount[player] or 0
end

-- ================================================================ drive loop

RunService.Heartbeat:Connect(function(dt)
	for model, data in pairs(activeVehicles) do
		local seat = data.Seat
		local occupant = seat.Occupant
		local throttle = 0
		local steer = 0
		local driven = false

		if occupant and occupant.Health > 0 then
			local occupantPlayer = Players:GetPlayerFromCharacter(occupant.Parent)
			if occupantPlayer then
				if occupantPlayer == data.Owner or model:GetAttribute("Unlocked") then
					driven = true
					throttle = seat.Throttle
					steer = seat.Steer

					-- hand network ownership to the driver for smooth physics (only on change)
					if data.LastNetworkOwner ~= occupantPlayer then
						data.LastNetworkOwner = occupantPlayer
						for _, part in ipairs(model:GetDescendants()) do
							if part:IsA("BasePart") then
								part:SetNetworkOwner(occupantPlayer)
							end
						end
					end
				else
					-- locked: eject
					occupant.Jump = true
				end
			end
		end

		local definition = data.Def
		local targetSpeed = throttle * definition.TopSpeed
		if throttle < 0 then
			targetSpeed = throttle * definition.TopSpeed * 0.45
		end

		local rate = definition.Acceleration
		if throttle == 0 or (data.CurrentSpeed ~= 0 and math.sign(data.CurrentSpeed) ~= math.sign(targetSpeed) and targetSpeed ~= 0) then
			rate = definition.BrakeForce
		end

		local newSpeed = data.CurrentSpeed
		if newSpeed < targetSpeed then
			newSpeed = math.min(targetSpeed, newSpeed + rate * dt)
		else
			newSpeed = math.max(targetSpeed, newSpeed - rate * dt)
		end
		if throttle == 0 and math.abs(newSpeed) < 2 then
			newSpeed = 0
		end
		data.CurrentSpeed = newSpeed

		for _, wheel in ipairs(data.Wheels) do
			if wheel.SteerServo then
				wheel.SteerServo.TargetAngle = -steer * 26
			end
			if wheel.DriveMotor then
				wheel.DriveMotor.AngularVelocity = -newSpeed / definition.WheelRadius
			end
		end

		-- brake lights
		local braking = throttle < 0 or (throttle == 0 and math.abs(newSpeed) > 1)
		for _, light in ipairs(data.BrakeLights) do
			if braking then
				light.Material = Enum.Material.Neon
				light.Color = Color3.fromRGB(255, 40, 40)
			else
				light.Material = Enum.Material.SmoothPlastic
				light.Color = Color3.fromRGB(120, 20, 20)
			end
		end

		-- engine sound
		if data.EngineSound then
			if driven then
				if not data.EngineSound.IsPlaying then
					data.EngineSound:Play()
				end
				local ratio = math.abs(newSpeed) / definition.TopSpeed
				data.EngineSound.PlaybackSpeed = 0.55 + ratio * 0.9
				data.EngineSound.Volume = 0.35 + ratio * 0.3
			else
				data.EngineSound.Volume = 0
				if data.EngineSound.IsPlaying then
					data.EngineSound:Stop()
				end
			end
		end

		-- flip prompt visibility
		local flipPrompt = data.Body:FindFirstChild("FlipPrompt")
		if flipPrompt and flipPrompt:IsA("ProximityPrompt") then
			local up = data.Body.CFrame.UpVector
			flipPrompt.Enabled = up.Y < 0.2
		end
	end
end)

-- ================================================================ remote actions

local function notify(player: Player, message: string, kind: string?)
	local hud = Remotes.getEvent("HUDState")
	if hud then
		hud:FireClient(player, "Notify", message, kind or "info")
	end
end

local function handleSpawn(player: Player, vehicleId: any)
	if type(vehicleId) ~= "string" then
		return
	end
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return
	end
	local owned = false
	for _, id in ipairs(profile.OwnedVehicles) do
		if id == vehicleId then
			owned = true
			break
		end
	end
	if not owned then
		notify(player, "You don't own that vehicle", "error")
		return
	end
	if (playerVehicleCount[player] or 0) >= Config.Vehicles.MaxSpawnedPerPlayer then
		notify(player, "You already have " .. Config.Vehicles.MaxSpawnedPerPlayer .. " vehicles out", "error")
		return
	end

	local root = Util.getRoot(player)
	if not root then
		return
	end
	local forward = root.CFrame.LookVector
	local spawnCFrame = CFrame.lookAt(root.Position + forward * 12 + Vector3.new(0, 4, 0), root.Position + forward * 40)

	local model = VehicleService.spawnVehicle(player, vehicleId, spawnCFrame)
	if model then
		playerVehicleCount[player] = (playerVehicleCount[player] or 0) + 1
		model.Destroying:Connect(function()
			playerVehicleCount[player] = math.max(0, (playerVehicleCount[player] or 1) - 1)
		end)
		notify(player, "Spawned your " .. model.Name, "success")
	end
end

local function handleDespawn(player: Player, model: any)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return
	end
	local data = activeVehicles[model]
	if not data or data.Owner ~= player then
		return
	end
	model:Destroy()
	notify(player, "Vehicle stored", "success")
end

local function handlePaint(player: Player, model: any, color: any)
	if typeof(model) ~= "Instance" or not model:IsA("Model") or typeof(color) ~= "Color3" then
		return
	end
	local data = activeVehicles[model]
	if not data or data.Owner ~= player then
		return
	end
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") and part:GetAttribute("Paintable") then
			part.Color = color
		end
	end
	local profile = DataServiceModule.getProfile(player)
	if profile then
		profile.VehicleColors[data.Def.Id] = { math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255) }
		DataServiceModule.markDirty(player)
	end
	notify(player, "Resprayed", "success")
end

local function handleLock(player: Player, model: any, unlocked: any)
	if typeof(model) ~= "Instance" or not model:IsA("Model") or type(unlocked) ~= "boolean" then
		return
	end
	local data = activeVehicles[model]
	if not data or data.Owner ~= player then
		return
	end
	model:SetAttribute("Unlocked", unlocked)
	local root = Util.getRoot(player)
	if root then
		local effects = Remotes.getEvent("Effects")
		if effects then
			effects:FireAllClients({ Type = "Sound", Name = "VehicleLock", Position = root.Position })
		end
	end
	notify(player, unlocked and "Vehicle unlocked" or "Vehicle locked", "success")
end

local function handleToggleHeadlights(player: Player, model: any)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return
	end
	local data = activeVehicles[model]
	if not data or data.Owner ~= player then
		return
	end
	data.HeadlightsOn = not data.HeadlightsOn
	for _, light in ipairs(data.Headlights) do
		local spot = light:FindFirstChildOfClass("SpotLight")
		if spot then
			spot.Brightness = data.HeadlightsOn and 3 or 0
		end
		light.Material = data.HeadlightsOn and Enum.Material.Neon or Enum.Material.SmoothPlastic
		light.Color = data.HeadlightsOn and Color3.fromRGB(255, 245, 200) or Color3.fromRGB(150, 145, 130)
	end
end

-- ================================================================ lifecycle

function VehicleService.wire(dataService: any, _services: {[string]: any})
	DataServiceModule = dataService
end

function VehicleService.start()
	VehicleRemote = Remotes.getEvent("Vehicle") :: RemoteEvent
	VehicleStateRemote = Remotes.getEvent("VehicleState") :: RemoteEvent

	VehicleRemote.OnServerEvent:Connect(function(player, action, a, b)
		if type(action) ~= "string" then
			return
		end
		if action == "Spawn" then
			handleSpawn(player, a)
		elseif action == "Despawn" then
			handleDespawn(player, a)
		elseif action == "Paint" then
			handlePaint(player, a, b)
		elseif action == "Lock" then
			handleLock(player, a, b == true)
		elseif action == "Headlights" then
			handleToggleHeadlights(player, a)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		for model, data in pairs(activeVehicles) do
			if data.Owner == player then
				model:Destroy()
			end
		end
		playerVehicleCount[player] = nil
	end)
end

return VehicleService
]========] },
	{ parent = {"ServerScriptService","NeighboursServer"}, class = "Folder", name = "NeighboursServerModules", src = nil },
	{ parent = {"ServerScriptService","NeighboursServer","NeighboursServerModules"}, class = "ModuleScript", name = "DealershipService", src = [========[
--!strict
-- NEIGHBOURS // DealershipService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Luxury dealership: rotating display cars on pedestals with buy prompts.
-- The dealership platform itself is built/located by MapService; this module attaches
-- the displays and handles purchases.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))
local VehicleDefinitions = require(Shared:WaitForChild("VehicleDefinitions"))

local DealershipService = {}

local DataServiceModule: any = nil
local VehicleService: any = nil

local displayConnections: {RBXScriptConnection} = {}

function DealershipService.registerDealershipPad(pad: BasePart)
	-- build display pedestals in two rows in front of the pad
	local baseCFrame = pad.CFrame
	local vehicles = VehicleDefinitions.getAll()

	local spacing = 14
	local rowDepth = 12
	local count = #vehicles
	local perRow = math.ceil(count / 2)

	for index, definition in ipairs(vehicles) do
		local row = if index <= perRow then 0 else 1
		local slot = if row == 0 then index - 1 else index - perRow - 1
		local offsetRight = (slot - (perRow - 1) / 2) * spacing
		local offsetForward = -row * rowDepth

		local pedestalCFrame = baseCFrame * CFrame.new(offsetRight, 1.2, offsetForward)

		local pedestal = Util.part({
			Name = "Pedestal_" .. definition.Id,
			Size = Vector3.new(9, 1.2, 9),
			Color = Color3.fromRGB(30, 30, 36),
			Material = Enum.Material.SmoothPlastic,
			CFrame = pedestalCFrame - Vector3.new(0, 1.2, 0) + Vector3.new(0, 0.6, 0),
			Parent = pad.Parent,
		})
		local neon = Util.part({
			Name = "PedestalGlow",
			Size = Vector3.new(9.4, 0.2, 9.4),
			Color = Color3.fromRGB(255, 196, 37),
			Material = Enum.Material.Neon,
			CFrame = pedestalCFrame + Vector3.new(0, 0.65, 0),
			Parent = pad.Parent,
		})

		local displayModel = VehicleService.buildVisualModel(definition, definition.DefaultColor)
		displayModel:PivotTo(baseCFrame * CFrame.new(offsetRight, 2.9, offsetForward) * CFrame.Angles(0, math.rad(180), 0))
		displayModel.Parent = pad.Parent

		-- slow rotation so every angle is visible
		local connection = RunService.Heartbeat:Connect(function()
			if displayModel.Parent and displayModel.PrimaryPart then
				displayModel:PivotTo(displayModel:GetPivot() * CFrame.Angles(0, math.rad(12) * 0.016, 0))
			end
		end)
		table.insert(displayConnections, connection)

		-- buy prompt
		local promptPart = Util.part({
			Name = "BuyTrigger_" .. definition.Id,
			Size = Vector3.new(6, 8, 6),
			Transparency = 1,
			CFrame = pedestalCFrame + Vector3.new(0, 4, 0),
			Parent = pad.Parent,
		})
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Buy " .. Util.formatMoney(definition.Price)
		prompt.ObjectText = definition.Name
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.MaxActivationDistance = 10
		prompt.HoldDuration = 0.4
		prompt.RequiresLineOfSight = false
		prompt.Parent = promptPart
		prompt.Triggered:Connect(function(player)
			DealershipService.tryPurchase(player, definition.Id)
		end)

		local label = Instance.new("BillboardGui")
		label.Size = UDim2.new(0, 200, 0, 60)
		label.StudsOffset = Vector3.new(0, 6, 0)
		label.AlwaysOnTop = false
		label.Parent = promptPart
		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, 0, 0.55, 0)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.TextScaled = true
		nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		nameLabel.Text = definition.Name
		nameLabel.Parent = label
		local priceLabel = Instance.new("TextLabel")
		priceLabel.Size = UDim2.new(1, 0, 0.45, 0)
		priceLabel.Position = UDim2.new(0, 0, 0.55, 0)
		priceLabel.BackgroundTransparency = 1
		priceLabel.Font = Enum.Font.Gotham
		priceLabel.TextScaled = true
		priceLabel.TextColor3 = Color3.fromRGB(255, 196, 37)
		priceLabel.Text = definition.Class .. " · " .. Util.formatMoney(definition.Price)
		priceLabel.Parent = label
	end
end

function DealershipService.tryPurchase(player: Player, vehicleId: string): (boolean, string)
	local definition = VehicleDefinitions.get(vehicleId)
	if not definition then
		return false, "Unknown vehicle"
	end
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return false, "Loading…"
	end
	for _, id in ipairs(profile.OwnedVehicles) do
		if id == vehicleId then
			return false, "You already own the " .. definition.Name
		end
	end
	if profile.Cash < definition.Price then
		return false, "Not enough cash — deposit at the bank"
	end
	if not DataServiceModule.tryRemoveCash(player, definition.Price) then
		return false, "Not enough cash — deposit at the bank"
	end
	table.insert(profile.OwnedVehicles, vehicleId)
	DataServiceModule.markDirty(player)

	local effects = Remotes.getEvent("Effects")
	local root = Util.getRoot(player)
	if effects and root then
		effects:FireAllClients({ Type = "Sound", Name = "Purchase", Position = root.Position })
	end
	local hud = Remotes.getEvent("HUDState")
	if hud then
		hud:FireClient(player, "Notify", "You bought the " .. definition.Name .. "!", "success")
		hud:FireClient(player, "OpenGarage")
	end
	return true, "Purchased " .. definition.Name
end

function DealershipService.wire(dataService: any, services: {[string]: any})
	DataServiceModule = dataService
	VehicleService = services["VehicleService"]
end

function DealershipService.start()
	Players.PlayerRemoving:Connect(function(player)
		-- nothing per-player; displays persist
	end)
end

return DealershipService
]========] },
	{ parent = {"ServerScriptService","NeighboursServer"}, class = "Folder", name = "NeighboursServerModules", src = nil },
	{ parent = {"ServerScriptService","NeighboursServer","NeighboursServerModules"}, class = "ModuleScript", name = "CharacterService", src = [========[
--!strict
-- NEIGHBOURS // CharacterService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Procedural character customisation: skin tones, hair (built from parts, colourable),
-- streetwear tops/bottoms/accessories. Everything the player owns is saved in their profile
-- and re-applied on every spawn. No clothing template images required.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))
local ClothingDefinitions = require(Shared:WaitForChild("ClothingDefinitions"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))

local CharacterService = {}

local DataServiceModule: any = nil

local CharacterRemote: RemoteEvent

-- ================================================================ build helpers

local function findLimb(character: Model, name: string): BasePart?
	return character:FindFirstChild(name) :: BasePart?
end

local function weldTo(parent: BasePart, part: BasePart)
	part.CanCollide = false
	part.Massless = true
	part.CFrame = parent.CFrame
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = parent
	weld.Part1 = part
	weld.Parent = part
	part.Parent = parent.Parent
end

local function clearTagged(character: Model, tag: string)
	for _, child in ipairs(character:GetChildren()) do
		if child:GetAttribute("NeighboursPiece") == tag then
			child:Destroy()
		end
	end
end

local function torsoPart(character: Model, name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material, tag: string, clearExisting: boolean?): BasePart?
	local torso = findLimb(character, "UpperTorso") or findLimb(character, "Torso")
	if not torso then
		return nil
	end
	if clearExisting then
		clearTagged(character, tag)
	end
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part:SetAttribute("NeighboursPiece", tag)
	part.CFrame = torso.CFrame * offset
	weldTo(torso, part)
	return part
end

-- ================================================================ appearance application

local function applySkin(character: Model, skinIndex: number)
	local tones = ClothingDefinitions.SkinTones
	local tone = tones[math.clamp(skinIndex, 1, #tones)]
	local bodyColors = character:FindFirstChildOfClass("BodyColors")
	if bodyColors then
		bodyColors.HeadColor3 = tone.Color
		bodyColors.TorsoColor3 = tone.Color
		bodyColors.LeftArmColor3 = tone.Color
		bodyColors.RightArmColor3 = tone.Color
		bodyColors.LeftLegColor3 = tone.Color
		bodyColors.RightLegColor3 = tone.Color
	end
end

local function applyHair(character: Model, hairId: string, colorIndex: number)
	local head = findLimb(character, "Head")
	if not head then
		return
	end
	clearTagged(character, "Hair")

	local hair = ClothingDefinitions.getHair(hairId)
	if not hair or hair.Id == "hair_bald" then
		return
	end

	local colorDef = ClothingDefinitions.HairColors[math.clamp(colorIndex, 1, #ClothingDefinitions.HairColors)]
	local color = colorDef.Color

	local function hairPart(size: Vector3, offset: CFrame, shape: string?): BasePart
		local part = Instance.new("Part")
		part.Name = "HairPiece"
		part.Size = size
		part.Color = color
		part.Material = Enum.Material.Slate
		part:SetAttribute("NeighboursPiece", "Hair")
		if shape == "Ball" then
			part.Shape = Enum.PartType.Ball
		elseif shape == "Cylinder" then
			part.Shape = Enum.PartType.Cylinder
		end
		part.CFrame = head.CFrame * offset
		return part
	end

	if hair.Id == "hair_buzz" then
		local part = hairPart(Vector3.new(1.15, 0.35, 1.15), CFrame.new(0, 0.45, 0))
		weldTo(head, part)
	elseif hair.Id == "hair_afro" then
		local part = hairPart(Vector3.new(1.9, 1.7, 1.9), CFrame.new(0, 0.55, 0), "Ball")
		weldTo(head, part)
	elseif hair.Id == "hair_fade" then
		local part = hairPart(Vector3.new(1.2, 0.3, 1.2), CFrame.new(0, 0.5, 0))
		weldTo(head, part)
		local back = hairPart(Vector3.new(1.1, 0.5, 0.25), CFrame.new(0, 0.28, 0.52))
		weldTo(head, back)
	elseif hair.Id == "hair_dreads" then
		for i = 1, 6 do
			local angle = (i / 6) * math.pi * 2
			local part = hairPart(Vector3.new(0.22, 1.3, 0.22), CFrame.new(math.cos(angle) * 0.55, 0.15, math.sin(angle) * 0.55))
			weldTo(head, part)
		end
		local top = hairPart(Vector3.new(1.25, 0.3, 1.25), CFrame.new(0, 0.5, 0))
		weldTo(head, top)
	end
end

local function applyTop(character: Model, itemId: string)
	local item = ClothingDefinitions.get(itemId)
	if not item or item.Type ~= "Top" then
		return
	end
	local torso = findLimb(character, "UpperTorso") or findLimb(character, "Torso")
	if not torso then
		return
	end
	clearTagged(character, "Top")

	local color = item.DefaultColor
	local thickness = 0.12
	local torsoSize = torso.Size

	if item.Kind == "Hoodie" then
		torsoPart(character, "HoodieBody", torsoSize + Vector3.new(thickness, 0.1, thickness) * 2, CFrame.new(0, 0, 0), color, Enum.Material.Fabric, "Top", true)
		-- hood
		local hood = Instance.new("Part")
		hood.Name = "HoodieHood"
		hood.Size = Vector3.new(1.3, 0.5, 0.4)
		hood.Color = color
		hood.Material = Enum.Material.Fabric
		hood:SetAttribute("NeighboursPiece", "Top")
		hood.CFrame = torso.CFrame * CFrame.new(0, torsoSize.Y / 2 + 0.1, 0.55)
		weldTo(torso, hood)
		-- sleeves
		for _, armName in ipairs({ "RightUpperArm", "LeftUpperArm", "Right Arm", "Left Arm" }) do
			local arm = findLimb(character, armName)
			if arm then
				torsoPart(character, armName .. "Sleeve", arm.Size + Vector3.new(0.14, 0, 0.14), CFrame.new(0, 0, 0), color, Enum.Material.Fabric, "Top", false)
			end
		end
	elseif item.Kind == "Tracksuit" then
		torsoPart(character, "TrackTop", torsoSize + Vector3.new(thickness, 0.1, thickness) * 2, CFrame.new(0, 0, 0), color, Enum.Material.Fabric, "Top", true)
		local stripe = torsoPart(character, "TrackStripe", Vector3.new(torsoSize.X + thickness * 4, 0.12, 0.05), CFrame.new(0, 0, -(torsoSize.Z / 2 + thickness * 2 + 0.01)), Color3.fromRGB(240, 240, 245), Enum.Material.SmoothPlastic, "Top", false)
	elseif item.Kind == "Jacket" then
		torsoPart(character, "JacketBody", torsoSize + Vector3.new(0.3, 0.15, 0.3), CFrame.new(0, 0, 0), color, Enum.Material.Fabric, "Top", true)
		torsoPart(character, "JacketCollar", Vector3.new(torsoSize.X * 0.9, 0.25, 0.35), CFrame.new(0, torsoSize.Y / 2 + 0.05, 0), Color3.fromRGB(50, 45, 40), Enum.Material.Fabric, "Top", false)
	elseif item.Kind == "Tee" then
		torsoPart(character, "TeeBody", torsoSize + Vector3.new(thickness, 0, thickness) * 2, CFrame.new(0, 0, 0), color, Enum.Material.Cloth, "Top", true)
	end
end

local function applyBottom(character: Model, itemId: string)
	local item = ClothingDefinitions.get(itemId)
	if not item or item.Type ~= "Bottom" then
		return
	end
	clearTagged(character, "Bottom")

	local legNames = { "RightUpperLeg", "LeftUpperLeg", "Right Leg", "Left Leg" }
	local lowerLegNames = { "RightLowerLeg", "LeftLowerLeg" }
	local firstLeg = true

	for _, legName in ipairs(legNames) do
		local leg = findLimb(character, legName)
		if leg then
			if item.Kind == "Shorts" then
				-- shorts only cover upper legs, in R6 the whole leg is one part so shorten visually
				if legName:find("Upper") or legName:find("Leg") == 1 then
					local size = leg.Size
					torsoPart(character, legName .. "Shorts", size * Vector3.new(1.15, 0.55, 1.15), CFrame.new(0, size.Y * 0.2, 0), item.DefaultColor, Enum.Material.Fabric, "Bottom", firstLeg)
				end
			else
				torsoPart(character, legName .. "Pants", leg.Size + Vector3.new(0.14, 0, 0.14), CFrame.new(0, 0, 0), item.DefaultColor, Enum.Material.Fabric, "Bottom", firstLeg)
			end
			firstLeg = false
		end
	end
	if item.Kind ~= "Shorts" then
		for _, legName in ipairs(lowerLegNames) do
			local leg = findLimb(character, legName)
			if leg then
				torsoPart(character, legName .. "Pants", leg.Size + Vector3.new(0.14, 0, 0.14), CFrame.new(0, 0, 0), item.DefaultColor, Enum.Material.Fabric, "Bottom", false)
			end
		end
	end
end

local function applyAccessory(character: Model, itemId: string)
	local item = ClothingDefinitions.get(itemId)
	if not item or item.Type ~= "Accessory" or item.Kind == "Trainers" then
		return
	end
	local head = findLimb(character, "Head")
	local torso = findLimb(character, "UpperTorso") or findLimb(character, "Torso")

	if item.Kind == "Cap" and head then
		local crown = Instance.new("Part")
		crown.Name = "CapCrown"
		crown.Size = Vector3.new(1.3, 0.35, 1.3)
		crown.Color = item.DefaultColor
		crown.Material = Enum.Material.Fabric
		crown:SetAttribute("NeighboursPiece", "Acc_" .. itemId)
		crown.CFrame = head.CFrame * CFrame.new(0, 0.55, 0)
		weldTo(head, crown)
		local brim = Instance.new("Part")
		brim.Name = "CapBrim"
		brim.Size = Vector3.new(1.2, 0.08, 0.7)
		brim.Color = item.DefaultColor
		brim.Material = Enum.Material.Fabric
		brim:SetAttribute("NeighboursPiece", "Acc_" .. itemId)
		brim.CFrame = head.CFrame * CFrame.new(0, 0.42, -0.9)
		weldTo(head, brim)
	elseif item.Kind == "Chain" and torso then
		local chain = Instance.new("Part")
		chain.Name = "Chain"
		chain.Size = Vector3.new(0.9, 0.08, 0.08)
		chain.Color = item.DefaultColor
		chain.Material = Enum.Material.Neon
		chain:SetAttribute("NeighboursPiece", "Acc_" .. itemId)
		chain.CFrame = torso.CFrame * CFrame.new(0, torso.Size.Y * 0.3, -(torso.Size.Z / 2 + 0.06))
		weldTo(torso, chain)
		local pendant = Instance.new("Part")
		pendant.Name = "Pendant"
		pendant.Size = Vector3.new(0.2, 0.25, 0.05)
		pendant.Color = item.DefaultColor
		pendant.Material = Enum.Material.Neon
		pendant:SetAttribute("NeighboursPiece", "Acc_" .. itemId)
		pendant.CFrame = torso.CFrame * CFrame.new(0, torso.Size.Y * 0.12, -(torso.Size.Z / 2 + 0.06))
		weldTo(torso, pendant)
	elseif item.Kind == "Mask" and head then
		local mask = Instance.new("Part")
		mask.Name = "SkiMask"
		mask.Size = Vector3.new(1.05, 1.05, 1.05)
		mask.Color = item.DefaultColor
		mask.Material = Enum.Material.Fabric
		mask:SetAttribute("NeighboursPiece", "Acc_" .. itemId)
		mask.CFrame = head.CFrame
		weldTo(head, mask)
		-- eye hole so the face isn't fully covered
		local eyes = Instance.new("Part")
		eyes.Name = "MaskEyes"
		eyes.Size = Vector3.new(0.8, 0.18, 0.1)
		eyes.Color = Color3.fromRGB(35, 30, 28)
		eyes.Material = Enum.Material.SmoothPlastic
		eyes:SetAttribute("NeighboursPiece", "Acc_" .. itemId)
		eyes.CFrame = head.CFrame * CFrame.new(0, 0.1, -0.5)
		weldTo(head, eyes)
	end
end

local function applyTrainers(character: Model, itemId: string)
	local item = ClothingDefinitions.get(itemId)
	if not item or item.Kind ~= "Trainers" then
		return
	end
	clearTagged(character, "Trainers")

	local feet = { "RightFoot", "LeftFoot", "Right Leg", "Left Leg" }
	for _, footName in ipairs(feet) do
		local foot = findLimb(character, footName)
		if foot then
			local size = foot.Size
			local isR15 = footName:find("Foot") ~= nil
			local trainer = Instance.new("Part")
			trainer.Name = footName .. "Trainer"
			trainer.Size = isR15 and Vector3.new(size.X + 0.2, 0.35, size.Z + 0.25) or Vector3.new(size.X + 0.2, 0.4, size.Z + 0.1)
			trainer.Color = item.DefaultColor
			trainer.Material = Enum.Material.Rubber
			trainer:SetAttribute("NeighboursPiece", "Trainers")
			local offset = isR15 and CFrame.new(0, -size.Y / 2 + 0.1, 0.08) or CFrame.new(0, -size.Y / 2 + 0.2, 0)
			trainer.CFrame = foot.CFrame * offset
			weldTo(foot, trainer)
		end
	end
end

-- ================================================================ public API

function CharacterService.applyAppearance(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return
	end
	local appearance = profile.Appearance

	applySkin(character, appearance.Skin)
	applyHair(character, appearance.Hair, appearance.HairColor)
	if appearance.Top then
		applyTop(character, appearance.Top)
	end
	if appearance.Bottom then
		applyBottom(character, appearance.Bottom)
	end
	applyTrainers(character, "shoes_trainers")
	for _, accessoryId in ipairs(appearance.Accessories) do
		applyAccessory(character, accessoryId)
	end
end

local function ownsClothing(profile: any, itemId: string): boolean
	for _, id in ipairs(profile.OwnedClothing) do
		if id == itemId then
			return true
		end
	end
	return false
end

local function notify(player: Player, message: string, kind: string?)
	local hud = Remotes.getEvent("HUDState")
	if hud then
		hud:FireClient(player, "Notify", message, kind or "info")
	end
end

local function handleBuy(player: Player, itemId: any)
	if type(itemId) ~= "string" then
		return
	end
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return
	end
	local item = ClothingDefinitions.get(itemId)
	local hair = ClothingDefinitions.getHair(itemId)
	local price = item and item.Price or (hair and hair.Price)
	local name = item and item.Name or (hair and hair.Name)
	if not price or not name then
		return
	end
	if ownsClothing(profile, itemId) then
		notify(player, "You already own the " .. name, "info")
		return
	end
	if not DataServiceModule.tryRemoveCash(player, price) then
		notify(player, "Not enough cash", "error")
		return
	end
	table.insert(profile.OwnedClothing, itemId)
	DataServiceModule.markDirty(player)
	notify(player, "Bought the " .. name .. "!", "success")
end

-- Public purchase entry used by ShopService for the clothing store / barber
function CharacterService.handleBuyPublic(player: Player, itemId: string)
	handleBuy(player, itemId)
end

local function handleWear(player: Player, itemId: any)	if type(itemId) ~= "string" then
		return
	end
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return
	end
	local item = ClothingDefinitions.get(itemId)
	if not item then
		return
	end
	if not ownsClothing(profile, itemId) then
		notify(player, "Buy it from the clothing store first", "error")
		return
	end
	if item.Type == "Top" then
		profile.Appearance.Top = itemId
	elseif item.Type == "Bottom" then
		profile.Appearance.Bottom = itemId
	elseif item.Type == "Accessory" then
		-- toggle accessory
		for index, id in ipairs(profile.Appearance.Accessories) do
			if id == itemId then
				table.remove(profile.Appearance.Accessories, index)
				DataServiceModule.markDirty(player)
				CharacterService.applyAppearance(player)
				return
			end
		end
		table.insert(profile.Appearance.Accessories, itemId)
	end
	DataServiceModule.markDirty(player)
	CharacterService.applyAppearance(player)
end

local function handleHair(player: Player, hairId: any)
	if type(hairId) ~= "string" then
		return
	end
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return
	end
	if not ownsClothing(profile, hairId) then
		local hair = ClothingDefinitions.getHair(hairId)
		if not hair then
			return
		end
		notify(player, "Visit the barber and buy this haircut first", "error")
		return
	end
	profile.Appearance.Hair = hairId
	DataServiceModule.markDirty(player)
	CharacterService.applyAppearance(player)
end

local function handleHairColor(player: Player, index: any)
	if type(index) ~= "number" then
		return
	end
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return
	end
	profile.Appearance.HairColor = math.clamp(math.floor(index), 1, #ClothingDefinitions.HairColors)
	DataServiceModule.markDirty(player)
	CharacterService.applyAppearance(player)
end

local function handleSkin(player: Player, index: any)
	if type(index) ~= "number" then
		return
	end
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return
	end
	profile.Appearance.Skin = math.clamp(math.floor(index), 1, #ClothingDefinitions.SkinTones)
	DataServiceModule.markDirty(player)
	CharacterService.applyAppearance(player)
end

-- ================================================================ lifecycle

function CharacterService.wire(dataService: any, _services: {[string]: any})
	DataServiceModule = dataService
end

function CharacterService.start()
	CharacterRemote = Remotes.getEvent("CharacterCustom") :: RemoteEvent

	CharacterRemote.OnServerEvent:Connect(function(player, action, arg)
		if type(action) ~= "string" then
			return
		end
		if action == "Buy" then
			handleBuy(player, arg)
		elseif action == "Wear" then
			handleWear(player, arg)
		elseif action == "Hair" then
			handleHair(player, arg)
		elseif action == "HairColor" then
			handleHairColor(player, arg)
		elseif action == "Skin" then
			handleSkin(player, arg)
		end
	end)

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			task.wait(0.6)
			DataServiceModule.onProfileLoaded(player, function()
				CharacterService.applyAppearance(player)
			end)
		end)
	end)
end

return CharacterService
]========] },
	{ parent = {"ServerScriptService","NeighboursServer"}, class = "Folder", name = "NeighboursServerModules", src = nil },
	{ parent = {"ServerScriptService","NeighboursServer","NeighboursServerModules"}, class = "ModuleScript", name = "ShopService", src = [========[
--!strict
-- NEIGHBOURS // ShopService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Gun shop, clothing store, barber shop and convenience store: prompts on map counters
-- open the matching client UI, purchases run through a validated RemoteFunction.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local WeaponDefinitions = require(Shared:WaitForChild("WeaponDefinitions"))
local ItemDefinitions = require(Shared:WaitForChild("ItemDefinitions"))
local ClothingDefinitions = require(Shared:WaitForChild("ClothingDefinitions"))

local ShopService = {}

local DataServiceModule: any = nil
local InventoryService: any = nil

local ShopQuery: RemoteFunction

local function attachShopPrompt(part: BasePart, objectText: string, uiKey: string)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "NeighboursShopPrompt_" .. uiKey
	prompt.ActionText = "Browse"
	prompt.ObjectText = objectText
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 9
	prompt.HoldDuration = 0.15
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function(player)
		local hud = Remotes.getEvent("HUDState")
		if hud then
			hud:FireClient(player, "OpenShop", uiKey)
		end
	end)
end

local function purchase(player: Player, kind: string, itemId: string): (boolean, string)
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return false, "Loading…"
	end

	if kind == "Weapon" then
		local weapon = WeaponDefinitions.get(itemId)
		if not weapon or weapon.Category == "Melee" then
			return false, "Not for sale"
		end
		if InventoryService.hasItem(player, itemId) then
			return false, "You already own the " .. weapon.Name
		end
		if profile.Cash < weapon.Price then
			return false, "Not enough cash"
		end
		if not DataServiceModule.tryRemoveCash(player, weapon.Price) then
			return false, "Not enough cash"
		end
		InventoryService.addItem(player, itemId, 1)
		return true, "Bought " .. weapon.Name .. " (check your inventory)"
	elseif kind == "Item" then
		local item = ItemDefinitions.get(itemId)
		if not item then
			return false, "Not for sale"
		end
		if profile.Cash < item.Price then
			return false, "Not enough cash"
		end
		if not item.Stackable and InventoryService.hasItem(player, itemId) then
			return false, "You already have one"
		end
		if not DataServiceModule.tryRemoveCash(player, item.Price) then
			return false, "Not enough cash"
		end
		InventoryService.addItem(player, itemId, 1)
		return true, "Bought " .. item.Name
	elseif kind == "Clothing" then
		-- routed through CharacterService for ownership + wearing
		local CharacterService = require(script.Parent:WaitForChild("CharacterService"))
		CharacterService.handleBuyPublic(player, itemId)
		return true, "Check your wardrobe"
	end
	return false, "Unknown purchase"
end

-- ================================================================ registration API

function ShopService.registerGunShop(counter: BasePart)
	attachShopPrompt(counter, "Gun Shop", "GunShop")
end

function ShopService.registerClothingStore(counter: BasePart)
	attachShopPrompt(counter, "Clothing Store", "ClothingStore")
end

function ShopService.registerBarberShop(counter: BasePart)
	attachShopPrompt(counter, "Barber Shop", "BarberShop")
end

function ShopService.registerConvenienceStore(counter: BasePart)
	attachShopPrompt(counter, "Corner Shop", "ConvenienceStore")
end

-- ================================================================ lifecycle

function ShopService.wire(dataService: any, services: {[string]: any})
	DataServiceModule = dataService
	InventoryService = services["InventoryService"]
end

function ShopService.start()
	ShopQuery = Remotes.getFunction("Shop") :: RemoteFunction

	ShopQuery.OnServerInvoke = function(player, kind, itemId)
		if type(kind) ~= "string" or type(itemId) ~= "string" then
			return false, "Bad request"
		end
		return purchase(player, kind, itemId)
	end
end

return ShopService
]========] },
	{ parent = {"ServerScriptService","NeighboursServer"}, class = "Folder", name = "NeighboursServerModules", src = nil },
	{ parent = {"ServerScriptService","NeighboursServer","NeighboursServerModules"}, class = "ModuleScript", name = "JobService", src = [========[
--!strict
-- NEIGHBOURS // JobService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Two repeatable jobs: pizza delivery (waypoint beacons) and trash collection (bags
-- scattered around the job hub). All payouts are server-authoritative.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))

local JobService = {}

local DataServiceModule: any = nil

local jobFolder: Folder
local activeJobs: {[Player]: {Type: string, Step: number, Total: number, Beacon: BasePart?}} = {}

local TRASH_BAG_OFFSETS = {
	Vector3.new(25, 1, 10), Vector3.new(-30, 1, 18), Vector3.new(12, 1, -28),
	Vector3.new(-18, 1, -22), Vector3.new(38, 1, -8), Vector3.new(-40, 1, -4),
	Vector3.new(8, 1, 32), Vector3.new(30, 1, 28),
}

local DELIVERY_POINTS = {
	Vector3.new(90, 2, -20), Vector3.new(-90, 2, 30), Vector3.new(140, 2, 60),
	Vector3.new(-130, 2, -40), Vector3.new(20, 2, -90), Vector3.new(-20, 2, 110),
}

local function notify(player: Player, message: string, kind: string?)
	local hud = Remotes.getEvent("HUDState")
	if hud then
		hud:FireClient(player, "Notify", message, kind or "info")
	end
end

local function pay(player: Player, amount: number, reason: string)
	DataServiceModule.addCash(player, amount)
	notify(player, reason .. " +" .. Util.formatMoney(amount), "success")
	local root = Util.getRoot(player)
	local effects = Remotes.getEvent("Effects")
	if root and effects then
		effects:FireAllClients({ Type = "Sound", Name = "Cash", Position = root.Position })
	end
end

-- ================================================================ beacons

local function makeBeacon(position: Vector3, labelText: string): BasePart
	local beacon = Util.part({
		Name = "JobBeacon", Size = Vector3.new(3, 6, 3), Transparency = 0.55,
		Color = Color3.fromRGB(255, 196, 37), Material = Enum.Material.Neon, CanCollide = false,
		CFrame = CFrame.new(position), Parent = jobFolder,
	})
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = labelText
	prompt.ObjectText = "Job"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = beacon
	return beacon
end

-- ================================================================ pizza delivery

local function nextDelivery(player: Player)
	local job = activeJobs[player]
	if not job then
		return
	end
	if job.Beacon then
		job.Beacon:Destroy()
	end
	job.Step += 1
	if job.Step > job.Total then
		pay(player, Config.Jobs.PizzaPay * 0.5, "Delivery bonus!")
		notify(player, "Shift complete! Grab another run at the job hub.", "success")
		activeJobs[player] = nil
		return
	end

	local point = DELIVERY_POINTS[math.random(1, #DELIVERY_POINTS)]
	local beacon = makeBeacon(point, "Deliver pizza")
	job.Beacon = beacon

	local prompt = beacon:FindFirstChildOfClass("ProximityPrompt")
	prompt.HoldDuration = 0.5
	prompt.Triggered:Connect(function(who)
		if who ~= player then
			return
		end
		local currentJob = activeJobs[who]
		if not currentJob or currentJob.Beacon ~= beacon then
			return
		end
		pay(who, Config.Jobs.PizzaPay, "Pizza delivered")
		nextDelivery(who)
	end)
end

local function startPizzaJob(player: Player)
	if activeJobs[player] then
		notify(player, "Finish your current job first", "error")
		return
	end
	activeJobs[player] = { Type = "Pizza", Step = 0, Total = Config.Jobs.PizzaDeliveries, Beacon = nil }
	notify(player, "Pizza run started — follow the beacons", "success")
	nextDelivery(player)
end

-- ================================================================ trash collection

local function startTrashJob(player: Player)
	if activeJobs[player] then
		notify(player, "Finish your current job first", "error")
		return
	end
	activeJobs[player] = { Type = "Trash", Step = 0, Total = Config.Jobs.TrashBags, Beacon = nil }

	-- spawn bags around the job hub
	local hubCFrame = jobHubCFrame
	for index = 1, Config.Jobs.TrashBags do
		local offset = TRASH_BAG_OFFSETS[(index - 1) % #TRASH_BAG_OFFSETS + 1]
		local bag = Util.part({
			Name = "TrashBag", Size = Vector3.new(2, 2, 2), Color = Color3.fromRGB(25, 28, 25),
			Material = Enum.Material.SmoothPlastic, CFrame = hubCFrame * offset, Parent = jobFolder,
		})
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Collect bag"
		prompt.ObjectText = "Trash"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.MaxActivationDistance = 7
		prompt.HoldDuration = 0.4
		prompt.RequiresLineOfSight = false
		prompt.Parent = bag
		prompt.Triggered:Connect(function(who)
			local job = activeJobs[who]
			if not job or job.Type ~= "Trash" then
				return
			end
			bag:Destroy()
			pay(who, Config.Jobs.TrashPay, "Bag collected")
			job.Step += 1
			if job.Step >= job.Total then
				notify(who, "Trash shift complete!", "success")
				activeJobs[who] = nil
			else
				notify(who, job.Step .. "/" .. job.Total .. " bags collected", "info")
			end
		end)
	end
	notify(player, "Trash shift started — collect the bags around the hub", "success")
end

local jobHubCFrame = CFrame.new()

-- ================================================================ lifecycle

function JobService.setupJobHub(spot: CFrame, triggerName: string)
	jobHubCFrame = spot

	local model = Instance.new("Model")
	model.Name = "NeighboursBuilding_JobHub"

	Util.part({
		Name = "JobHubPad", Size = Vector3.new(18, 1, 14), Color = Color3.fromRGB(40, 40, 46),
		Material = Enum.Material.Concrete, CFrame = spot * CFrame.new(0, 0.5, 0), Parent = model,
	})
	Util.part({
		Name = "JobHubSign", Size = Vector3.new(10, 2.4, 0.3), Color = Color3.fromRGB(15, 15, 18),
		Material = Enum.Material.SmoothPlastic, CFrame = spot * CFrame.new(0, 7, -7), Parent = model,
	})
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.CanvasSize = Vector2.new(400, 100)
	surface.Parent = model:FindFirstChild("JobHubSign")
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 196, 37)
	label.Text = "WORK · EARN"
	label.Parent = surface

	model.Parent = jobFolder

	-- pizza start prompt
	local pizzaTrigger = Util.part({
		Name = "PizzaJobTrigger", Size = Vector3.new(3, 6, 3), Transparency = 1, CanCollide = false,
		CFrame = spot * CFrame.new(-4, 4, 0), Parent = model,
	})
	local pizzaPrompt = Instance.new("ProximityPrompt")
	pizzaPrompt.ActionText = "Start pizza run"
	pizzaPrompt.ObjectText = "Pizza Delivery · $" .. Config.Jobs.PizzaPay .. "/drop"
	pizzaPrompt.KeyboardKeyCode = Enum.KeyCode.E
	pizzaPrompt.MaxActivationDistance = 8
	pizzaPrompt.RequiresLineOfSight = false
	pizzaPrompt.Parent = pizzaTrigger
	pizzaPrompt.Triggered:Connect(startPizzaJob)

	-- trash start prompt
	local trashTrigger = Util.part({
		Name = "TrashJobTrigger", Size = Vector3.new(3, 6, 3), Transparency = 1, CanCollide = false,
		CFrame = spot * CFrame.new(4, 4, 0), Parent = model,
	})
	local trashPrompt = Instance.new("ProximityPrompt")
	trashPrompt.ActionText = "Start trash shift"
	trashPrompt.ObjectText = "Trash Collection · $" .. Config.Jobs.TrashPay .. "/bag"
	trashPrompt.KeyboardKeyCode = Enum.KeyCode.E
	trashPrompt.MaxActivationDistance = 8
	trashPrompt.RequiresLineOfSight = false
	trashPrompt.Parent = trashTrigger
	trashPrompt.Triggered:Connect(startTrashJob)
end

function JobService.wire(dataService: any, _services: {[string]: any})
	DataServiceModule = dataService
end

function JobService.start()
	jobFolder = workspace:FindFirstChild("NeighboursLocations") :: Folder
	if not jobFolder then
		jobFolder = Instance.new("Folder")
		jobFolder.Name = "NeighboursLocations"
		jobFolder.Parent = workspace
	end

	Players.PlayerRemoving:Connect(function(player)
		local job = activeJobs[player]
		if job and job.Beacon then
			job.Beacon:Destroy()
		end
		activeJobs[player] = nil
	end)
end

return JobService
]========] },
	{ parent = {"ServerScriptService","NeighboursServer"}, class = "Folder", name = "NeighboursServerModules", src = nil },
	{ parent = {"ServerScriptService","NeighboursServer","NeighboursServerModules"}, class = "ModuleScript", name = "InteractionService", src = [========[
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
]========] },
	{ parent = {"ServerScriptService","NeighboursServer"}, class = "Folder", name = "NeighboursServerModules", src = nil },
	{ parent = {"ServerScriptService","NeighboursServer","NeighboursServerModules"}, class = "ModuleScript", name = "SafeZoneService", src = [========[
--!strict
-- NEIGHBOURS // SafeZoneService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Safe zones: no fighting inside, slow healing while you stand in one.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Config = require(Shared:WaitForChild("Config"))

local SafeZoneService = {}

local zones: {[BasePart]: number} = {}

function SafeZoneService.registerSafeZone(zonePart: BasePart, radius: number?)
	local radius = radius or 40
	zonePart.CanCollide = false
	zonePart.CanQuery = false
	zonePart.CanTouch = true
	zonePart.Transparency = 1
	zones[zonePart] = radius

	zonePart.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			character:SetAttribute("InSafeZone", true)
		end
	end)

	zonePart.TouchEnded:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and character:GetAttribute("InSafeZone") then
			-- only clear if the player isn't touching another zone
			task.wait(0.2)
			if not SafeZoneService.isInZone(character :: Model) then
				character:SetAttribute("InSafeZone", false)
			end
		end
	end)
end

function SafeZoneService.isInZone(character: Model): boolean
	if not character:GetAttribute("InSafeZone") then
		return false
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	for zone, radius in pairs(zones) do
		if zone.Parent then
			local zoneCenter = zone.Position
			local dx = math.abs(root.Position.X - zoneCenter.X)
			local dy = math.abs(root.Position.Y - zoneCenter.Y)
			local dz = math.abs(root.Position.Z - zoneCenter.Z)
			if dx <= radius and dz <= radius and dy <= 30 then
				return true
			end
		end
	end
	character:SetAttribute("InSafeZone", false)
	return false
end

function SafeZoneService.wire(_dataService: any, _services: {[string]: any})
end

function SafeZoneService.start()
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in ipairs(Players:GetPlayers()) do
				local character = player.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if character and humanoid and humanoid.Health > 0 and humanoid.Health < humanoid.MaxHealth then
					if SafeZoneService.isInZone(character) then
						humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + Config.SafeZones.HealPerSecond)
					end
				end
			end
		end
	end)
end

return SafeZoneService
]========] },
	{ parent = {"ServerScriptService","NeighboursServer"}, class = "Folder", name = "NeighboursServerModules", src = nil },
	{ parent = {"ServerScriptService","NeighboursServer","NeighboursServerModules"}, class = "ModuleScript", name = "MapService", src = [========[
--!strict
-- NEIGHBOURS // MapService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Bridges your existing NEIGHBOURS map with the systems.
--
-- HOW MAP INTEGRATION WORKS:
-- 1. For each location below, the service first looks for a part named exactly like the
--    trigger name (e.g. "Neighbours_GunShop") anywhere in Workspace. If you place one,
--    the system attaches itself to YOUR part and builds nothing.
-- 2. If no part exists, it builds a compact styled building at the configured CFrame so
--    the game is playable out of the box. Your existing map is never modified or removed.
-- All built objects live in a single "NeighboursLocations" folder — move or delete it freely.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))

local MapService = {}

local DataServiceModule: any = nil
local EconomyService: any = nil
local ShopService: any = nil
local DealershipService: any = nil
local SafeZoneService: any = nil
local JobService: any = nil

local locationsFolder: Folder

-- Anchor for all fallback buildings. Move the built folder in Studio instead of editing here,
-- or place your own trigger parts with the names below.
local DOWNTOWN_ANCHOR = CFrame.new(60, 0.5, 40)

local LOCATION_SPOTS: {[string]: CFrame} = {
	GunShop = DOWNTOWN_ANCHOR * CFrame.new(0, 0, 0),
	ClothingStore = DOWNTOWN_ANCHOR * CFrame.new(-40, 0, 0),
	BarberShop = DOWNTOWN_ANCHOR * CFrame.new(-80, 0, 0),
	Bank = DOWNTOWN_ANCHOR * CFrame.new(40, 0, 0),
	ConvenienceStore = DOWNTOWN_ANCHOR * CFrame.new(80, 0, 0),
	Dealership = DOWNTOWN_ANCHOR * CFrame.new(0, 0, 60),
	JobHub = DOWNTOWN_ANCHOR * CFrame.new(-40, 0, 60),
	SafeZone = DOWNTOWN_ANCHOR * CFrame.new(40, 0, 60),
	SafeZone2 = DOWNTOWN_ANCHOR * CFrame.new(-80, 0, 60),
	ATM = DOWNTOWN_ANCHOR * CFrame.new(20, 0, 20),
	ATM2 = DOWNTOWN_ANCHOR * CFrame.new(-60, 0, 20),
	ATM3 = DOWNTOWN_ANCHOR * CFrame.new(60, 0, 80),
	House = DOWNTOWN_ANCHOR * CFrame.new(100, 0, 0),
	House2 = DOWNTOWN_ANCHOR * CFrame.new(100, 0, 30),
	Garage = DOWNTOWN_ANCHOR * CFrame.new(0, 0, -30),
}

-- ================================================================ building helpers

local function buildWalls(model: Model, cframe: CFrame, width: number, depth: number, height: number, wallColor: Color3)
	local thickness = 0.6
	-- back wall
	Util.part({
		Name = "WallBack", Size = Vector3.new(width, height, thickness), Color = wallColor,
		Material = Enum.Material.Concrete, CFrame = cframe * CFrame.new(0, height / 2, depth / 2), Parent = model,
	})
	-- left wall
	Util.part({
		Name = "WallLeft", Size = Vector3.new(thickness, height, depth), Color = wallColor,
		Material = Enum.Material.Concrete, CFrame = cframe * CFrame.new(-width / 2, height / 2, 0), Parent = model,
	})
	-- right wall
	Util.part({
		Name = "WallRight", Size = Vector3.new(thickness, height, depth), Color = wallColor,
		Material = Enum.Material.Concrete, CFrame = cframe * CFrame.new(width / 2, height / 2, 0), Parent = model,
	})
	-- front wall split by a door gap
	local doorWidth = 5
	local sideWidth = (width - doorWidth) / 2
	Util.part({
		Name = "WallFrontL", Size = Vector3.new(sideWidth, height, thickness), Color = wallColor,
		Material = Enum.Material.Concrete, CFrame = cframe * CFrame.new(-(doorWidth / 2 + sideWidth / 2), height / 2, -depth / 2), Parent = model,
	})
	Util.part({
		Name = "WallFrontR", Size = Vector3.new(sideWidth, height, thickness), Color = wallColor,
		Material = Enum.Material.Concrete, CFrame = cframe * CFrame.new(doorWidth / 2 + sideWidth / 2, height / 2, -depth / 2), Parent = model,
	})
	Util.part({
		Name = "DoorTop", Size = Vector3.new(doorWidth, height - 6, thickness), Color = wallColor,
		Material = Enum.Material.Concrete, CFrame = cframe * CFrame.new(0, height - (height - 6) / 2, -depth / 2), Parent = model,
	})
	-- roof
	Util.part({
		Name = "Roof", Size = Vector3.new(width + 1, 0.5, depth + 1), Color = Color3.fromRGB(35, 35, 40),
		Material = Enum.Material.Concrete, CFrame = cframe * CFrame.new(0, height + 0.25, 0), Parent = model,
	})
	-- interior light
	local lightPart = Util.part({
		Name = "CeilingLight", Size = Vector3.new(width * 0.5, 0.2, depth * 0.5), Color = Color3.fromRGB(255, 250, 230),
		Material = Enum.Material.Neon, CanCollide = false, CFrame = cframe * CFrame.new(0, height - 0.4, 0), Parent = model,
	})
	local light = Instance.new("PointLight")
	light.Brightness = 1.5
	light.Range = 40
	light.Parent = lightPart
end

local function buildSign(model: Model, cframe: CFrame, width: number, height: number, text: string, color: Color3)
	local sign = Util.part({
		Name = "Sign", Size = Vector3.new(width, height, 0.3), Color = Color3.fromRGB(15, 15, 18),
		Material = Enum.Material.SmoothPlastic, CFrame = cframe, Parent = model,
	})
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.CanvasSize = Vector2.new(400, 100)
	surface.Parent = sign
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = surface
	return sign
end

local function buildCounter(model: Model, cframe: CFrame, offset: CFrame): BasePart
	return Util.part({
		Name = "Counter", Size = Vector3.new(6, 3, 1.5), Color = Color3.fromRGB(50, 50, 58),
		Material = Enum.Material.Wood, CFrame = cframe * offset, Parent = model,
	})
end

-- Builds a fallback building and returns (model, counterPart)
local function buildBuilding(name: string, spot: CFrame, signText: string, accentColor: Color3): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = "NeighboursBuilding_" .. name

	local floor = Util.part({
		Name = "Floor", Size = Vector3.new(20, 1, 16), Color = Color3.fromRGB(40, 40, 46),
		Material = Enum.Material.Concrete, CFrame = spot * CFrame.new(0, 0.5, 0), Parent = model,
	})
	local baseCFrame = spot * CFrame.new(0, 1, 0)
	buildWalls(model, baseCFrame, 20, 16, 10, Color3.fromRGB(60, 60, 68))
	buildSign(model, spot * CFrame.new(0, 11.5, -8.2), 14, 2.2, signText, accentColor)
	local counter = buildCounter(model, baseCFrame, CFrame.new(0, 1.5, 4))

	model.Parent = locationsFolder
	return model, counter
end

local function findTrigger(triggerName: string): BasePart?
	for _, descendant in ipairs(workspace:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant.Name == triggerName then
			return descendant
		end
	end
	return nil
end

-- ================================================================ location setup

local function setupGunShop()
	local trigger = findTrigger("Neighbours_GunShop")
	if trigger then
		ShopService.registerGunShop(trigger)
		return
	end
	local model, counter = buildBuilding("GunShop", LOCATION_SPOTS.GunShop, "AMMU-NATION STREET", Color3.fromRGB(255, 196, 37))
	ShopService.registerGunShop(counter)
end

local function setupClothingStore()
	local trigger = findTrigger("Neighbours_ClothingStore")
	if trigger then
		ShopService.registerClothingStore(trigger)
		return
	end
	local model, counter = buildBuilding("ClothingStore", LOCATION_SPOTS.ClothingStore, "FRESH FITS", Color3.fromRGB(120, 200, 255))
	ShopService.registerClothingStore(counter)
end

local function setupBarberShop()
	local trigger = findTrigger("Neighbours_BarberShop")
	if trigger then
		ShopService.registerBarberShop(trigger)
		return
	end
	local model, counter = buildBuilding("BarberShop", LOCATION_SPOTS.BarberShop, "BARBER", Color3.fromRGB(235, 77, 61))
	ShopService.registerBarberShop(counter)
end

local function setupConvenienceStore()
	local trigger = findTrigger("Neighbours_ConvenienceStore")
	if trigger then
		ShopService.registerConvenienceStore(trigger)
		return
	end
	local model, counter = buildBuilding("ConvenienceStore", LOCATION_SPOTS.ConvenienceStore, "24/7 CORNER SHOP", Color3.fromRGB(88, 200, 120))
	ShopService.registerConvenienceStore(counter)
end

local function setupBank()
	local trigger = findTrigger("Neighbours_Bank")
	if trigger then
		EconomyService.registerAtm(trigger)
		return
	end
	local model, counter = buildBuilding("Bank", LOCATION_SPOTS.Bank, "NEIGHBOURS BANK", Color3.fromRGB(88, 200, 120))
	-- bank interior: counter works as ATM
	EconomyService.registerAtm(counter)
end

local function setupDealership()
	local trigger = findTrigger("Neighbours_Dealership")
	if trigger then
		DealershipService.registerDealershipPad(trigger)
		return
	end
	local spot = LOCATION_SPOTS.Dealership
	local model = Instance.new("Model")
	model.Name = "NeighboursBuilding_Dealership"
	local pad = Util.part({
		Name = "Neighbours_DealershipPad", Size = Vector3.new(40, 1, 34), Color = Color3.fromRGB(30, 30, 36),
		Material = Enum.Material.Concrete, CFrame = spot * CFrame.new(0, 0.5, 0), Parent = model,
	})
	buildSign(model, spot * CFrame.new(0, 9, -18), 24, 3, "PRESTIGE MOTORS", Color3.fromRGB(255, 196, 37))
	model.Parent = locationsFolder
	DealershipService.registerDealershipPad(pad)
end

local function setupSafeZone(spotKey: string, triggerName: string, radius: number)
	local trigger = findTrigger(triggerName)
	if trigger then
		SafeZoneService.registerSafeZone(trigger, radius)
		return
	end
	local zone = Util.part({
		Name = triggerName, Size = Vector3.new(radius * 2, 30, radius * 2), Transparency = 1,
		Anchored = true, CanCollide = false, CanQuery = false, CFrame = LOCATION_SPOTS[spotKey] * CFrame.new(0, 15, 0),
		Parent = locationsFolder,
	})
	-- subtle ground marker
	Util.part({
		Name = triggerName .. "_Ground", Size = Vector3.new(radius * 2, 0.15, radius * 2), Color = Color3.fromRGB(88, 200, 120),
		Material = Enum.Material.Neon, Transparency = 0.75, CanCollide = false, CanQuery = false,
		CFrame = LOCATION_SPOTS[spotKey] * CFrame.new(0, 0.1, 0), Parent = locationsFolder,
	})
	SafeZoneService.registerSafeZone(zone, radius)
end

local function setupAtm(spotKey: string)
	local trigger = findTrigger("Neighbours_ATM_" .. spotKey)
	if trigger then
		EconomyService.registerAtm(trigger)
		return
	end
	local atm = Util.part({
		Name = "Neighbours_ATM_" .. spotKey, Size = Vector3.new(3, 4.5, 1.5), Color = Color3.fromRGB(30, 32, 38),
		Material = Enum.Material.Metal, CFrame = LOCATION_SPOTS[spotKey] * CFrame.new(0, 2.25, 0), Parent = locationsFolder,
	})
	Util.part({
		Name = "ATMScreen", Size = Vector3.new(2.2, 1.6, 0.1), Color = Color3.fromRGB(88, 200, 120),
		Material = Enum.Material.Neon, CFrame = LOCATION_SPOTS[spotKey] * CFrame.new(0, 2.8, -0.8), Parent = locationsFolder,
	})
	EconomyService.registerAtm(atm)
end

local function setupHouse(spotKey: string, triggerName: string)
	if findTrigger(triggerName) then
		return
	end
	local spot = LOCATION_SPOTS[spotKey]
	local model = Instance.new("Model")
	model.Name = "NeighboursBuilding_House_" .. spotKey
	Util.part({
		Name = "Floor", Size = Vector3.new(16, 1, 14), Color = Color3.fromRGB(70, 60, 52),
		Material = Enum.Material.Wood, CFrame = spot * CFrame.new(0, 0.5, 0), Parent = model,
	})
	buildWalls(model, spot * CFrame.new(0, 1, 0), 16, 14, 8, Color3.fromRGB(120, 100, 80))
	buildSign(model, spot * CFrame.new(0, 9.5, -7.2), 8, 1.6, "HOME", Color3.fromRGB(255, 220, 150))
	-- couch for sitting
	local couch = Util.part({
		Name = "Couch", Size = Vector3.new(6, 1.4, 2.5), Color = Color3.fromRGB(90, 60, 70),
		Material = Enum.Material.Fabric, CFrame = spot * CFrame.new(0, 2.2, 4), Parent = model,
	})
	local seat = Instance.new("Seat")
	seat.Size = Vector3.new(5.5, 0.4, 2.2)
	seat.Color = Color3.fromRGB(110, 75, 85)
	seat.Material = Enum.Material.Fabric
	seat.CFrame = spot * CFrame.new(0, 3.1, 4)
	seat.Parent = model
	model.Parent = locationsFolder
end

local function setupGarage()
	local trigger = findTrigger("Neighbours_Garage")
	if trigger then
		return
	end
	local spot = LOCATION_SPOTS.Garage
	local model = Instance.new("Model")
	model.Name = "NeighboursBuilding_Garage"
	Util.part({
		Name = "GaragePad", Size = Vector3.new(16, 0.5, 16), Color = Color3.fromRGB(25, 25, 30),
		Material = Enum.Material.Concrete, CFrame = spot * CFrame.new(0, 0.25, 0), Parent = model,
	})
	buildSign(model, spot * CFrame.new(0, 6, -8), 10, 1.8, "GARAGE", Color3.fromRGB(160, 160, 172))
	model.Parent = locationsFolder
end

-- ================================================================ lifecycle

function MapService.wire(dataService: any, services: {[string]: any})
	DataServiceModule = dataService
	EconomyService = services["EconomyService"]
	ShopService = services["ShopService"]
	DealershipService = services["DealershipService"]
	SafeZoneService = services["SafeZoneService"]
	JobService = services["JobService"]
end

function MapService.start()
	locationsFolder = Instance.new("Folder")
	locationsFolder.Name = "NeighboursLocations"
	locationsFolder.Parent = workspace

	setupGunShop()
	setupClothingStore()
	setupBarberShop()
	setupConvenienceStore()
	setupBank()
	setupDealership()
	setupSafeZone("SafeZone", "Neighbours_SafeZone", 40)
	setupSafeZone("SafeZone2", "Neighbours_SafeZone2", 40)
	setupAtm("ATM")
	setupAtm("ATM2")
	setupAtm("ATM3")
	setupHouse("House", "Neighbours_House")
	setupHouse("House2", "Neighbours_House2")
	setupGarage()
	JobService.setupJobHub(LOCATION_SPOTS.JobHub, "Neighbours_JobHub")

	print("[Neighbours] Map locations ready. Trigger part names you can place in your own map:")
	print("  Neighbours_GunShop, Neighbours_ClothingStore, Neighbours_BarberShop,")
	print("  Neighbours_ConvenienceStore, Neighbours_Bank, Neighbours_Dealership,")
	print("  Neighbours_SafeZone, Neighbours_SafeZone2, Neighbours_ATM_ATM,")
	print("  Neighbours_House, Neighbours_House2, Neighbours_Garage, Neighbours_JobHub")
end

return MapService
]========] },
	{ parent = {"StarterPlayer","StarterPlayerScripts"}, class = "LocalScript", name = "NeighboursClient", src = [========[
--!strict
-- NEIGHBOURS // Client Bootstrap
-- LocalScript named "NeighboursClient" placed in StarterPlayer > StarterPlayerScripts.
-- All client ModuleScripts below are children of this LocalScript.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local script = script :: Instance & {NeighboursClientModules: Folder}
local Modules = script:WaitForChild("NeighboursClientModules")

local controllerNames = {
	"UIBuilder",
	"EffectsController",
	"HUDController",
	"InputController",
	"Menus",
}

local controllers: {[string]: any} = {}
for _, name in ipairs(controllerNames) do
	local module = Modules:WaitForChild(name)
	controllers[name] = require(module)
	print("[Neighbours] Loaded controller: " .. name)
end

for _, name in ipairs(controllerNames) do
	local controller = controllers[name]
	if type(controller) == "table" and controller.start then
		task.spawn(function()
			local ok, err = pcall(function()
				controller:start(controllers)
			end)
			if not ok then
				warn("[Neighbours] Controller failed to start: " .. name .. " - " .. tostring(err))
			end
		end)
	end
end

print("[Neighbours] Client ready.")
]========] },
	{ parent = {"StarterPlayer","StarterPlayerScripts","NeighboursClient"}, class = "Folder", name = "NeighboursClientModules", src = nil },
	{ parent = {"StarterPlayer","StarterPlayerScripts","NeighboursClient","NeighboursClientModules"}, class = "ModuleScript", name = "UIBuilder", src = [========[
--!strict
-- NEIGHBOURS // UIBuilder
-- ModuleScript inside the "NeighboursClient" LocalScript (StarterPlayerScripts)
-- Dark urban theme + widget factory used by every menu, plus the notification system.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Config = require(Shared:WaitForChild("Config"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))

local UIBuilder = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local root: ScreenGui? = nil

-- ================================================================ low-level helpers

function UIBuilder.create(className: string, props: {[string]: any}, parent: Instance?): Instance
	local inst = Instance.new(className)
	for key, value in pairs(props) do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	if parent then
		inst.Parent = parent
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function UIBuilder.corner(parent: Instance, radius: number?)
	return UIBuilder.create("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, parent)
end

function UIBuilder.stroke(parent: Instance, color: Color3?, thickness: number?)
	return UIBuilder.create("UIStroke", {
		Color = color or Color3.fromRGB(60, 60, 70),
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

function UIBuilder.label(props: {[string]: any}, parent: Instance?): TextLabel
	local defaults: {[string]: any} = {
		BackgroundTransparency = 1,
		Font = Config.Theme.FontLight,
		TextColor3 = Config.Theme.Text,
		TextSize = 15,
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in pairs(props) do
		defaults[key] = value
	end
	return UIBuilder.create("TextLabel", defaults, parent) :: TextLabel
end

function UIBuilder.button(props: {[string]: any}, parent: Instance?): TextButton
	local defaults: {[string]: any} = {
		BackgroundColor3 = Config.Theme.PanelLight,
		Font = Config.Theme.Font,
		TextColor3 = Config.Theme.Text,
		TextSize = 14,
		Text = "Button",
		AutoButtonColor = true,
		BorderSizePixel = 0,
	}
	for key, value in pairs(props) do
		defaults[key] = value
	end
	local button = UIBuilder.create("TextButton", defaults, parent) :: TextButton
	UIBuilder.corner(button, 6)
	return button
end

function UIBuilder.panel(props: {[string]: any}, parent: Instance?): Frame
	local defaults: {[string]: any} = {
		BackgroundColor3 = Config.Theme.Panel,
		BorderSizePixel = 0,
	}
	for key, value in pairs(props) do
		defaults[key] = value
	end
	local frame = UIBuilder.create("Frame", defaults, parent) :: Frame
	UIBuilder.corner(frame, 10)
	return frame
end

function UIBuilder.scrollingFrame(props: {[string]: any}, parent: Instance?): ScrollingFrame
	local defaults: {[string]: any} = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Config.Theme.Accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}
	for key, value in pairs(props) do
		defaults[key] = value
	end
	local frame = UIBuilder.create("ScrollingFrame", defaults, parent) :: ScrollingFrame
	UIBuilder.create("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, frame)
	return frame
end

function UIBuilder.getRoot(): ScreenGui
	if root and root.Parent then
		return root
	end
	root = UIBuilder.create("ScreenGui", {
		Name = "NeighboursUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true,
	}, playerGui) :: ScreenGui
	return root
end

-- ================================================================ feedback

function UIBuilder.playSound(soundName: string)
	local id = (SoundIds :: any)[soundName]
	if not id then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = 0.5
	sound.Parent = SoundService
	sound:Play()
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	task.delay(4, function()
		sound:Destroy()
	end)
end

local function notifyInternal(message: string, kind: string)
	UIBuilder.playSound(kind == "error" and "Error" or "Notify")
	local gui = UIBuilder.getRoot()
	local container = gui:FindFirstChild("Notifications")
	if not container then
		container = UIBuilder.create("Frame", {
			Name = "Notifications",
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 360, 0, 400),
			Position = UDim2.new(0.5, -180, 0, 60),
			Parent = gui,
		})
		UIBuilder.create("UIListLayout", {
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
		}, container)
	end

	local color = Config.Theme.Accent
	if kind == "error" then
		color = Config.Theme.Danger
	elseif kind == "success" then
		color = Config.Theme.Success
	end

	local toast = UIBuilder.panel({
		Name = "Toast",
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = Config.Theme.Panel,
		BackgroundTransparency = 0.1,
	}, container)
	local bar = UIBuilder.create("Frame", {
		Name = "Bar",
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 4, 1, 0),
		Parent = toast,
	})
	UIBuilder.corner(bar, 2)
	UIBuilder.label({
		Size = UDim2.new(1, -20, 1, 0),
		Position = UDim2.new(0, 14, 0, 0),
		Text = message,
		TextSize = 14,
		Font = Config.Theme.Font,
		TextWrapped = true,
	}, toast)

	task.delay(3.2, function()
		if toast.Parent then
			TweenService:Create(toast, TweenInfo.new(0.3), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			task.wait(0.35)
			toast:Destroy()
		end
	end)
end

function UIBuilder.notify(message: string, kind: string?)
	task.spawn(notifyInternal, message, kind or "info")
end

return UIBuilder
]========] },
	{ parent = {"StarterPlayer","StarterPlayerScripts","NeighboursClient"}, class = "Folder", name = "NeighboursClientModules", src = nil },
	{ parent = {"StarterPlayer","StarterPlayerScripts","NeighboursClient","NeighboursClientModules"}, class = "ModuleScript", name = "EffectsController", src = [========[
--!strict
-- NEIGHBOURS // EffectsController
-- ModuleScript inside the "NeighboursClient" LocalScript (StarterPlayerScripts)
-- Client-side visual + audio effects replicated from the server:
-- muzzle flashes, tracers, impacts, hit sparks, damage numbers, hitmarkers, 3D sounds.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Config = require(Shared:WaitForChild("Config"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))

local EffectsController = {}

local player = Players.LocalPlayer
local UIBuilder: any = nil

local function tempPart(props: {[string]: any}, lifetime: number): BasePart
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props) do
		(part :: any)[key] = value
	end
	part.Parent = workspace
	Debris:AddItem(part, lifetime)
	return part
end

local function play3DSound(name: string, position: Vector3)
	local id = (SoundIds :: any)[name]
	if not id then
		return
	end
	local part = tempPart({
		Name = "NeighboursSoundAnchor",
		Size = Vector3.new(0.2, 0.2, 0.2),
		Transparency = 1,
		CFrame = CFrame.new(position),
	}, 3)
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = 0.8
	sound.RollOffMaxDistance = 180
	sound.Parent = part
	sound:Play()
end

local function damageNumber(position: Vector3, amount: number, color: Color3)
	local part = tempPart({
		Name = "DamageNumber",
		Size = Vector3.new(0.2, 0.2, 0.2),
		Transparency = 1,
		CFrame = CFrame.new(position) * CFrame.new(math.random(-40, 40) / 100, 0, math.random(-40, 40) / 100),
	}, 0.9)
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.new(0, 100, 0, 40)
	billboard.AlwaysOnTop = true
	billboard.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Config.Theme.Font
	label.TextSize = 22
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.4
	label.Text = "-" .. math.floor(amount + 0.5)
	label.Parent = billboard

	TweenService:Create(part, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = part.CFrame * CFrame.new(0, 2.2, 0),
	}):Play()
	TweenService:Create(label, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

local function burst(position: Vector3, color: Color3, count: number, speed: number)
	local part = tempPart({
		Name = "BurstAnchor",
		Size = Vector3.new(0.2, 0.2, 0.2),
		Transparency = 1,
		CFrame = CFrame.new(position),
	}, 0.8)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 0.9
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.28),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Lifetime = NumberRange.new(0.2, 0.45)
	emitter.Speed = NumberRange.new(speed * 0.4, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Enabled = false
	emitter.Parent = part
	emitter:Emit(count)
end

local function hitmarker()
	local gui = UIBuilder.getRoot()
	local marker = gui:FindFirstChild("Hitmarker")
	if not marker then
		marker = UIBuilder.create("TextLabel", {
			Name = "Hitmarker",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, -20),
			Size = UDim2.new(0, 80, 0, 30),
			Font = Config.Theme.Font,
			TextSize = 20,
			TextColor3 = Color3.fromRGB(255, 90, 70),
			Text = "✕ HIT",
			Visible = false,
		}, gui)
	end
	marker.TextTransparency = 0
	marker.Visible = true
	TweenService:Create(marker, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
	UIBuilder.playSound("Hitmarker")
end

-- ================================================================ event handling

local function handleEffect(payload: {[any]: any})
	local effectType = payload.Type
	if effectType == "MuzzleFlash" then
		burst(payload.Position :: Vector3, Color3.fromRGB(255, 210, 120), 8, 22)
		local flash = tempPart({
			Name = "MuzzleFlash",
			Size = Vector3.new(0.35, 0.35, 0.35),
			Color = Color3.fromRGB(255, 220, 140),
			Material = Enum.Material.Neon,
			CFrame = CFrame.new(payload.Position :: Vector3),
		}, 0.05)
		local light = Instance.new("PointLight")
		light.Brightness = 6
		light.Range = 12
		light.Color = Color3.fromRGB(255, 210, 130)
		light.Parent = flash

	elseif effectType == "Tracer" then
		local from = payload.From :: Vector3
		local to = payload.To :: Vector3
		local distance = (to - from).Magnitude
		if distance < 0.5 then
			return
		end
		local tracer = tempPart({
			Name = "Tracer",
			Size = Vector3.new(0.08, 0.08, distance),
			Color = Color3.fromRGB(255, 226, 150),
			Material = Enum.Material.Neon,
			Transparency = 0.25,
			CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -distance / 2),
		}, 0.07)
		TweenService:Create(tracer, TweenInfo.new(0.07), { Transparency = 1 }):Play()

	elseif effectType == "Impact" then
		burst(payload.Position :: Vector3, Color3.fromRGB(200, 200, 200), 6, 12)

	elseif effectType == "HitSpark" then
		local position = payload.Position :: Vector3
		burst(position, Color3.fromRGB(255, 90, 60), 14, 18)
		damageNumber(position, payload.Amount :: number, Color3.fromRGB(255, 90, 60))
		UIBuilder.playSound("PunchHit")

	elseif effectType == "BlockSpark" then
		burst(payload.Position :: Vector3, Color3.fromRGB(120, 200, 255), 10, 14)

	elseif effectType == "Hitmarker" then
		if payload.Player == player.Name then
			hitmarker()
		end

	elseif effectType == "Knockdown" then
		UIBuilder.playSound("Knockdown")

	elseif effectType == "Sound" then
		play3DSound(payload.Name :: string, payload.Position :: Vector3)

	elseif effectType == "CashPopup" then
		local part = tempPart({
			Name = "CashPopup",
			Size = Vector3.new(0.2, 0.2, 0.2),
			Transparency = 1,
			CFrame = CFrame.new(payload.Position :: Vector3),
		}, 1.2)
		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.new(0, 120, 0, 40)
		billboard.AlwaysOnTop = true
		billboard.Parent = part
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.Font = Config.Theme.Font
		label.TextSize = 20
		label.TextColor3 = Color3.fromRGB(120, 230, 130)
		label.Text = "+$" .. tostring(payload.Amount)
		label.Parent = billboard
		TweenService:Create(part, TweenInfo.new(1.1), { CFrame = part.CFrame * CFrame.new(0, 2.4, 0) }):Play()
	end
end

-- ================================================================ lifecycle

function EffectsController.start(_controllers: {[string]: any})
	UIBuilder = _controllers["UIBuilder"]
	local effects = Remotes.getEvent("Effects") :: RemoteEvent
	effects.OnClientEvent:Connect(handleEffect)
end

return EffectsController
]========] },
	{ parent = {"StarterPlayer","StarterPlayerScripts","NeighboursClient"}, class = "Folder", name = "NeighboursClientModules", src = nil },
	{ parent = {"StarterPlayer","StarterPlayerScripts","NeighboursClient","NeighboursClientModules"}, class = "ModuleScript", name = "HUDController", src = [========[
--!strict
-- NEIGHBOURS // HUDController
-- ModuleScript inside the "NeighboursClient" LocalScript (StarterPlayerScripts)
-- The urban HUD: cash, bank, health + armour bars, weapon info with ammo, a speedometer
-- while driving, and routing for server-opened UI and notifications.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))

local HUDController = {}

local player = Players.LocalPlayer
local UIBuilder: any = nil

local cashLabel: TextLabel
local bankLabel: TextLabel
local healthBar: Frame
local healthFill: Frame
local armourBar: Frame
local armourFill: Frame
local weaponLabel: TextLabel
local ammoLabel: TextLabel
local speedFrame: Frame
local speedLabel: TextLabel
local speedUnit: TextLabel

local magCount: number? = nil
local reserveLight = 0
local reserveShell = 0

local function buildHUD()
	local gui = UIBuilder.getRoot()

	-- top-left: money
	local moneyPanel = UIBuilder.panel({
		Name = "MoneyPanel",
		Position = UDim2.new(0, 16, 0, 16),
		Size = UDim2.new(0, 210, 0, 68),
		BackgroundColor3 = Config.Theme.Background,
		BackgroundTransparency = 0.25,
	}, gui)
	UIBuilder.stroke(moneyPanel, Config.Theme.Accent, 1)

	cashLabel = UIBuilder.label({
		Name = "Cash",
		Position = UDim2.new(0, 12, 0, 6),
		Size = UDim2.new(1, -24, 0, 28),
		Font = Config.Theme.Font,
		TextSize = 22,
		TextColor3 = Color3.fromRGB(140, 230, 140),
		Text = "$0",
	}, moneyPanel)
	bankLabel = UIBuilder.label({
		Name = "Bank",
		Position = UDim2.new(0, 12, 0, 36),
		Size = UDim2.new(1, -24, 0, 22),
		TextSize = 16,
		TextColor3 = Config.Theme.AccentAlt,
		Text = "Bank: $0",
	}, moneyPanel)

	-- bottom-left: health + armour
	local vitals = UIBuilder.panel({
		Name = "Vitals",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -16),
		Size = UDim2.new(0, 240, 0, 62),
		BackgroundColor3 = Config.Theme.Background,
		BackgroundTransparency = 0.25,
	}, gui)

	local healthBack = UIBuilder.create("Frame", {
		Name = "HealthBack",
		BackgroundColor3 = Color3.fromRGB(45, 45, 52),
		BorderSizePixel = 0,
		Position = UDim2.new(0, 12, 0, 10),
		Size = UDim2.new(1, -24, 0, 18),
	}, vitals)
	UIBuilder.corner(healthBack, 4)
	healthBar = UIBuilder.create("Frame", {
		Name = "HealthClip",
		BackgroundColor3 = Color3.fromRGB(45, 45, 52),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
	}, healthBack)
	UIBuilder.corner(healthBar, 4)
	healthFill = UIBuilder.create("Frame", {
		Name = "HealthFill",
		BackgroundColor3 = Color3.fromRGB(88, 200, 120),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
	}, healthBar)
	UIBuilder.corner(healthFill, 4)
	UIBuilder.label({
		Name = "HealthText",
		Size = UDim2.new(1, 0, 1, 0),
		Font = Config.Theme.Font,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "100",
		ZIndex = 3,
	}, healthBack)

	local armourBack = UIBuilder.create("Frame", {
		Name = "ArmourBack",
		BackgroundColor3 = Color3.fromRGB(45, 45, 52),
		BorderSizePixel = 0,
		Position = UDim2.new(0, 12, 0, 36),
		Size = UDim2.new(1, -24, 0, 14),
	}, vitals)
	UIBuilder.corner(armourBack, 4)
	armourBar = armourBack
	armourFill = UIBuilder.create("Frame", {
		Name = "ArmourFill",
		BackgroundColor3 = Config.Theme.AccentAlt,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 0, 1, 0),
	}, armourBack)
	UIBuilder.corner(armourFill, 4)

	-- bottom-right: weapon info
	local weaponPanel = UIBuilder.panel({
		Name = "WeaponPanel",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.new(0, 210, 0, 62),
		BackgroundColor3 = Config.Theme.Background,
		BackgroundTransparency = 0.25,
	}, gui)
	weaponLabel = UIBuilder.label({
		Name = "WeaponName",
		Position = UDim2.new(0, 12, 0, 6),
		Size = UDim2.new(1, -24, 0, 24),
		Font = Config.Theme.Font,
		TextSize = 16,
		Text = "FISTS",
	}, weaponPanel)
	ammoLabel = UIBuilder.label({
		Name = "Ammo",
		Position = UDim2.new(0, 12, 0, 32),
		Size = UDim2.new(1, -24, 0, 22),
		TextSize = 18,
		TextColor3 = Config.Theme.TextDim,
		Text = "",
	}, weaponPanel)

	-- bottom-center: speedometer
	speedFrame = UIBuilder.panel({
		Name = "Speedometer",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.new(0, 170, 0, 70),
		BackgroundColor3 = Config.Theme.Background,
		BackgroundTransparency = 0.25,
		Visible = false,
	}, gui)
	speedLabel = UIBuilder.label({
		Name = "Speed",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.new(1, 0, 0, 40),
		Font = Config.Theme.Font,
		TextSize = 34,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextColor3 = Config.Theme.Accent,
		Text = "0",
	}, speedFrame)
	speedUnit = UIBuilder.label({
		Name = "Unit",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -6),
		Size = UDim2.new(1, 0, 0, 16),
		TextSize = 12,
		TextColor3 = Config.Theme.TextDim,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "MPH",
	}, speedFrame)
end

local function updateWeaponDisplay()
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if not tool then
		weaponLabel.Text = "FISTS"
		ammoLabel.Text = ""
		return
	end
	local weaponId = tool:GetAttribute("WeaponId")
	local Shared = game:GetService("ReplicatedStorage"):FindFirstChild("NeighboursShared")
	local WeaponDefinitions = Shared and require(Shared:WaitForChild("WeaponDefinitions"))
	if not weaponId or not WeaponDefinitions then
		weaponLabel.Text = tool.Name
		ammoLabel.Text = ""
		return
	end
	local weapon = WeaponDefinitions.get(weaponId)
	if not weapon then
		return
	end
	weaponLabel.Text = string.upper(weapon.Name)
	if weapon.MagSize then
		local reserve = weapon.Category == "Shotgun" and reserveShell or reserveLight
		ammoLabel.Text = tostring(magCount or weapon.MagSize) .. " / " .. tostring(reserve)
	else
		ammoLabel.Text = "MELEE"
	end
end

local function updateVitals()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local ratio = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
	healthFill.Size = UDim2.new(ratio, 0, 1, 0)
	healthFill.BackgroundColor3 = ratio > 0.5 and Color3.fromRGB(88, 200, 120)
		or (ratio > 0.25 and Color3.fromRGB(240, 180, 60) or Config.Theme.Danger)
	local text = healthFill.Parent.Parent:FindFirstChild("HealthText")
	if text then
		(text :: TextLabel).Text = tostring(math.floor(humanoid.Health + 0.5))
	end
end

-- ================================================================ speedometer

local function updateSpeedometer()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seatPart = humanoid and humanoid.SeatPart
	if seatPart and seatPart:IsA("VehicleSeat") and seatPart.Parent then
		speedFrame.Visible = true
		local velocity = seatPart.AssemblyLinearVelocity
		local flatSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		speedLabel.Text = tostring(math.floor(flatSpeed * 2 + 0.5))
	else
		speedFrame.Visible = false
	end
end

-- ================================================================ lifecycle

function HUDController.start(_controllers: {[string]: any})
	UIBuilder = _controllers["UIBuilder"]
	buildHUD()

	local hudRemote = Remotes.getEvent("HUDState") :: RemoteEvent

	hudRemote.OnClientEvent:Connect(function(kind, a, b)
		if kind == "Profile" and type(a) == "table" then
			cashLabel.Text = Util.formatMoney(a.Cash or 0)
			bankLabel.Text = "Bank: " .. Util.formatMoney(a.Bank or 0)
			if a.Armour and armourFill then
				armourFill.Size = UDim2.new(math.clamp(a.Armour / 100, 0, 1), 0, 1, 0)
			end
			if a.Ammo then
				reserveLight = a.Ammo.Light or 0
				reserveShell = a.Ammo.Shell or 0
			end
			updateWeaponDisplay()
		elseif kind == "Notify" and type(a) == "string" then
			UIBuilder.notify(a, tostring(b))
		elseif kind == "OpenBanking" then
			local Menus = _controllers["Menus"]
			Menus.open("Bank")
		elseif kind == "OpenShop" and type(a) == "string" then
			local Menus = _controllers["Menus"]
			Menus.open("Shop", a)
		elseif kind == "OpenGarage" then
			local Menus = _controllers["Menus"]
			Menus.open("Garage")
		end
	end)

	local inventoryRemote = Remotes.getEvent("Inventory") :: RemoteEvent
	inventoryRemote.OnClientEvent:Connect(function(kind, data)
		if kind == "Sync" and type(data) == "table" then
			magCount = data.Mag
			local Menus = _controllers["Menus"]
			Menus.updateInventory(data)
			updateWeaponDisplay()
		end
	end)

	local interactionRemote = Remotes.getEvent("Interaction") :: RemoteEvent
	interactionRemote.OnClientEvent:Connect(function(kind, a)
		local Menus = _controllers["Menus"]
		if kind == "TradeRequest" and type(a) == "string" then
			Menus.incomingTrade(a)
		elseif kind == "TradeOpened" and type(a) == "string" then
			Menus.openTrade(a)
		elseif kind == "TradeClosed" then
			Menus.closeTrade()
		end
	end)

	RunService.RenderStepped:Connect(function()
		updateVitals()
		updateSpeedometer()
	end)

	player.CharacterAdded:Connect(function()
		task.wait(0.4)
		local inventoryRemote2 = Remotes.getEvent("Inventory")
		inventoryRemote2 and inventoryRemote2:FireServer("RequestSync")
	end)
	task.delay(0.5, function()
		local inventoryRemote2 = Remotes.getEvent("Inventory")
		inventoryRemote2 and inventoryRemote2:FireServer("RequestSync")
	end)
end

return HUDController
]========] },
	{ parent = {"StarterPlayer","StarterPlayerScripts","NeighboursClient"}, class = "Folder", name = "NeighboursClientModules", src = nil },
	{ parent = {"StarterPlayer","StarterPlayerScripts","NeighboursClient","NeighboursClientModules"}, class = "ModuleScript", name = "InputController", src = [========[
--!strict
-- NEIGHBOURS // InputController
-- ModuleScript inside the "NeighboursClient" LocalScript (StarterPlayerScripts)
-- All combat/weapon/vehicle input:
--   M1  punch / fire / melee swing      F  heavy punch
--   C   block (hold)                    Q  dodge (movement direction)
--   R   reload                          H  headlights   L  vehicle lock
--   M   quick inventory                 TAB  main menu

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local InputController = {}

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local combatRemote: RemoteEvent
local weaponRemote: RemoteEvent
local vehicleRemote: RemoteEvent
local Menus: any

local firingHeld = false
local blockHeld = false
local lastFireAttempt = 0

local function getEquippedWeaponId(): string?
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if tool then
		return tool:GetAttribute("WeaponId")
	end
	return nil
end

local function getCameraRayDirection(): Vector3
	return camera.CFrame.LookVector
end

local function getMuzzleOrigin(): Vector3
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return (root.CFrame * CFrame.new(0, 1.2, -1)).Position
	end
	return camera.CFrame.Position
end

local function tryFire()
	local weaponId = getEquippedWeaponId()
	if not weaponId then
		return
	end
	local Shared = game:GetService("ReplicatedStorage"):FindFirstChild("NeighboursShared")
	local WeaponDefinitions = Shared and require(Shared:WaitForChild("WeaponDefinitions"))
	local weapon = WeaponDefinitions and WeaponDefinitions.get(weaponId)
	if not weapon then
		return
	end
	if weapon.Category == "Melee" then
		weaponRemote:FireServer("Melee", weaponId)
		return
	end
	if weapon.MagSize then
		weaponRemote:FireServer("Fire", weaponId, getMuzzleOrigin(), getCameraRayDirection())
		local fireRate = weapon.FireRate or 5
		lastFireAttempt = os.clock()
		if weapon.Auto then
			task.delay(1 / fireRate, function()
				if firingHeld and getEquippedWeaponId() == weaponId then
					tryFire()
				end
			end)
		end
	end
end

local function handlePrimary(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		firingHeld = true
		local weaponId = getEquippedWeaponId()
		if weaponId then
			tryFire()
		else
			combatRemote:FireServer("Punch")
		end
	elseif state == Enum.UserInputState.End then
		firingHeld = false
	end
	return Enum.ContextActionResult.Pass
end

local function handleHeavy(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		combatRemote:FireServer("Heavy")
	end
	return Enum.ContextActionResult.Pass
end

local function handleBlock(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		blockHeld = true
		combatRemote:FireServer("Block", true)
	elseif state == Enum.UserInputState.End then
		blockHeld = false
		combatRemote:FireServer("Block", false)
	end
	return Enum.ContextActionResult.Sink
end

local function handleDodge(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		local moveDirection = Vector3.zero
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			moveDirection = humanoid.MoveDirection
		end
		if moveDirection.Magnitude < 0.1 then
			moveDirection = camera.CFrame.LookVector
		end
		combatRemote:FireServer("Dodge", moveDirection)
	end
	return Enum.ContextActionResult.Sink
end

local function handleReload(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		weaponRemote:FireServer("Reload")
	end
	return Enum.ContextActionResult.Sink
end

local function handleHeadlights(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local seat = humanoid and humanoid.SeatPart
		if seat and seat:IsA("VehicleSeat") then
			local vehicleModel = seat:FindFirstAncestorOfClass("Model")
			if vehicleModel then
				vehicleRemote:FireServer("Headlights", vehicleModel)
			end
		end
	end
	return Enum.ContextActionResult.Pass
end

local function handleLock(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		local userId = player.UserId
		for _, model in ipairs(workspace:GetChildren()) do
			if model:IsA("Model") and model:GetAttribute("IsVehicle") and model:GetAttribute("OwnerUserId") == userId then
				vehicleRemote:FireServer("Lock", model, not model:GetAttribute("Unlocked"))
			end
		end
	end
	return Enum.ContextActionResult.Pass
end

local function handleMenu(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		Menus.toggle()
	end
	return Enum.ContextActionResult.Sink
end

local function handleQuickInventory(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		Menus.open("Inventory")
	end
	return Enum.ContextActionResult.Sink
end

-- ================================================================ lifecycle

function InputController.start(_controllers: {[string]: any})
	Menus = _controllers["Menus"]
	combatRemote = Remotes.getEvent("Combat") :: RemoteEvent
	weaponRemote = Remotes.getEvent("Weapon") :: RemoteEvent
	vehicleRemote = Remotes.getEvent("Vehicle") :: RemoteEvent

	ContextActionService:BindAction("NeighboursPrimary", handlePrimary, true, Enum.UserInputType.MouseButton1, Enum.UserInputType.Touch)
	ContextActionService:BindAction("NeighboursHeavy", handleHeavy, true, Enum.KeyCode.F)
	ContextActionService:BindAction("NeighboursBlock", handleBlock, true, Enum.KeyCode.C)
	ContextActionService:BindAction("NeighboursDodge", handleDodge, true, Enum.KeyCode.Q)
	ContextActionService:BindAction("NeighboursReload", handleReload, true, Enum.KeyCode.R)
	ContextActionService:BindAction("NeighboursHeadlights", handleHeadlights, true, Enum.KeyCode.H)
	ContextActionService:BindAction("NeighboursLock", handleLock, true, Enum.KeyCode.L)
	ContextActionService:BindAction("NeighboursMenu", handleMenu, true, Enum.KeyCode.Tab)
	ContextActionService:BindAction("NeighboursQuickInv", handleQuickInventory, true, Enum.KeyCode.M)

	-- mobile buttons
	ContextActionService:SetTitle("NeighboursHeavy", "HEAVY")
	ContextActionService:SetTitle("NeighboursBlock", "BLOCK")
	ContextActionService:SetTitle("NeighboursDodge", "DODGE")
	ContextActionService:SetTitle("NeighboursReload", "RELOAD")

	-- reload automatically when trying to fire empty (client convenience; server still validates)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.SeatPart == nil then
				local tool = character and character:FindFirstChildOfClass("Tool")
				local weaponId = tool and tool:GetAttribute("WeaponId")
				if weaponId and blockHeld == false then
					-- no-op; blocking state kept in sync server-side
				end
			end
		end
	end)

	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.Died:Connect(function()
			blockHeld = false
			combatRemote:FireServer("Block", false)
		end)
	end)
end

return InputController
]========] },
	{ parent = {"StarterPlayer","StarterPlayerScripts","NeighboursClient"}, class = "Folder", name = "NeighboursClientModules", src = nil },
	{ parent = {"StarterPlayer","StarterPlayerScripts","NeighboursClient","NeighboursClientModules"}, class = "ModuleScript", name = "Menus", src = [========[
--!strict
-- NEIGHBOURS // Menus
-- ModuleScript inside the "NeighboursClient" LocalScript (StarterPlayerScripts)
-- One dark urban window with tabs: Inventory · Garage · Bank · Wardrobe · Shop · Players · Settings.
-- Also handles the incoming trade request prompt and the live trade window.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))
local WeaponDefinitions = require(Shared:WaitForChild("WeaponDefinitions"))
local ItemDefinitions = require(Shared:WaitForChild("ItemDefinitions"))
local ClothingDefinitions = require(Shared:WaitForChild("ClothingDefinitions"))
local VehicleDefinitions = require(Shared:WaitForChild("VehicleDefinitions"))

local Menus = {}

local player = Players.LocalPlayer
local UIBuilder: any = nil

local interactionRemote: RemoteEvent
local vehicleRemote: RemoteEvent
local inventoryRemote: RemoteEvent
local economyQuery: RemoteFunction
local shopQuery: RemoteFunction
local characterRemote: RemoteEvent

local window: Frame
local tabButtons: {[string]: TextButton} = {}
local pages: {[string]: Frame} = {}
local currentPage: string? = nil
local currentShopKey = "GunShop"

local inventoryData: {Items: {{Id: string, Count: number}}, Ammo: any, Equipped: string?, Mag: number?} =
	{ Items = {}, Ammo = { Light = 0, Shell = 0 }, Equipped = nil, Mag = nil }

local ownedVehicles: {string} = {}
local vehicleColors: {[string]: {number}} = {}

local tradeFrame: Frame? = nil
local tradePartner: string? = nil
local tradeMySelection: {[string]: boolean} = {}
local tradeMyCashBox: TextBox? = nil
local tradeTheirSummary: TextLabel? = nil

-- ================================================================ window scaffold

local refreshBankPage: () -> ()
local refreshWardrobePage: () -> ()
local refreshShopPage: () -> ()
local refreshPlayersPage: () -> ()
local refreshGaragePage: () -> ()

local function setPage(name: string, arg: any?)
	for tabName, button in pairs(tabButtons) do
		button.BackgroundColor3 = tabName == name and Config.Theme.PanelLight or Config.Theme.Panel
		button.TextColor3 = tabName == name and Config.Theme.Accent or Config.Theme.TextDim
	end
	for pageName, page in pairs(pages) do
		page.Visible = pageName == name
	end
	currentPage = name

	if name == "Bank" then
		refreshBankPage()
	elseif name == "Wardrobe" then
		refreshWardrobePage()
	elseif name == "Shop" then
		refreshShopPage()
	elseif name == "Players" then
		refreshPlayersPage()
	elseif name == "Garage" then
		refreshGaragePage()
	end
end

function Menus.toggle()
	if not window then
		return
	end
	window.Visible = not window.Visible
	UIBuilder.playSound("MenuOpen")
end

function Menus.open(tab: string, arg: any?)
	if not window then
		return
	end
	if arg then
		currentShopKey = arg
	end
	setPage(tab)
	window.Visible = true
	UIBuilder.playSound("MenuOpen")
end

-- ================================================================ row helper

local function makeRow(parent: Frame, height: number): Frame
	local row = UIBuilder.panel({
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = Config.Theme.PanelLight,
		BackgroundTransparency = 0.3,
	}, parent)
	return row
end

-- ================================================================ pages

local function buildInventoryPage(page: Frame)
	local list = UIBuilder.scrollingFrame({
		Size = UDim2.new(1, 0, 1, 0),
	}, page)

	local ammoRow = makeRow(list :: Frame, 44)
	UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 4),
		Size = UDim2.new(1, -20, 0, 18),
		Font = Config.Theme.Font,
		TextSize = 13,
		TextColor3 = Config.Theme.TextDim,
		Text = "AMMO RESERVE",
	}, ammoRow)
	local ammoText = UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 22),
		Size = UDim2.new(1, -20, 0, 18),
		Font = Config.Theme.Font,
		TextSize = 15,
		Text = "Light: 0 · Shells: 0",
	}, ammoRow)
	ammoText.Name = "AmmoText"

	local refresh = UIBuilder.button({
		Size = UDim2.new(1, 0, 0, 36),
		Text = "REFRESH",
		BackgroundColor3 = Config.Theme.Panel,
		TextColor3 = Config.Theme.TextDim,
	}, list :: Frame)
	refresh.MouseButton1Click:Connect(function()
		inventoryRemote:FireServer("RequestSync")
	end)

	local itemsAnchor = UIBuilder.create("Frame", {
		Name = "ItemsAnchor",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 100,
	}, list :: Frame)
	UIBuilder.create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, itemsAnchor)
	itemsAnchor:SetAttribute("IsItemsAnchor", true)
end

local function refreshInventoryPage()
	local page = pages["Inventory"]
	if not page then
		return
	end
	local list = page:FindFirstChildOfClass("ScrollingFrame")
	if not list then
		return
	end
	local ammoRow = list:FindFirstChildOfClass("Frame")
	if ammoRow then
		local ammoText = ammoRow:FindFirstChild("AmmoText")
		if ammoText and ammoText:IsA("TextLabel") then
			ammoText.Text = "Light: " .. tostring(inventoryData.Ammo.Light or 0) .. " · Shells: " .. tostring(inventoryData.Ammo.Shell or 0)
		end
	end
	local anchor = nil
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") and child:GetAttribute("IsItemsAnchor") then
			anchor = child
		end
	end
	if not anchor then
		return
	end
	for _, child in ipairs(anchor:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	for _, entry in ipairs(inventoryData.Items) do
		local item = ItemDefinitions.get(entry.Id)
		local weapon = WeaponDefinitions.get(entry.Id)
		local name = item and item.Name or (weapon and weapon.Name or entry.Id)
		local icon = item and item.Icon or "🔫"
		local description = item and item.Description or (weapon and weapon.Description or "")

		local row = makeRow(anchor, 56)
		UIBuilder.label({
			Position = UDim2.new(0, 10, 0, 6),
			Size = UDim2.new(0.5, 0, 0, 22),
			Font = Config.Theme.Font,
			TextSize = 15,
			Text = icon .. "  " .. name .. (entry.Count > 1 and ("  x" .. entry.Count) or ""),
		}, row)
		UIBuilder.label({
			Position = UDim2.new(0, 10, 0, 30),
			Size = UDim2.new(0.62, -20, 0, 20),
			TextSize = 12,
			TextColor3 = Config.Theme.TextDim,
			Text = description,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, row)

		local equipped = inventoryData.Equipped == entry.Id
		local actionButton = UIBuilder.button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0, 110, 0, 36),
			Text = equipped and "UNEQUIP" or (weapon and "EQUIP" or "USE"),
			BackgroundColor3 = equipped and Config.Theme.Danger or Config.Theme.Accent,
			TextColor3 = equipped and Color3.new(1, 1, 1) or Color3.fromRGB(20, 20, 20),
		}, row)
		actionButton.MouseButton1Click:Connect(function()
			UIBuilder.playSound("MenuClick")
			if equipped then
				inventoryRemote:FireServer("Unequip", entry.Id)
			elseif weapon then
				inventoryRemote:FireServer("Equip", entry.Id)
			else
				inventoryRemote:FireServer("Use", entry.Id)
			end
		end)
	end
end

local function buildGaragePage(page: Frame)
	local list = UIBuilder.scrollingFrame({ Size = UDim2.new(1, 0, 1, 0) }, page)
	list.Name = "GarageList"

	local colorsRow = makeRow(list :: Frame, 80)
	colorsRow.Name = "ColorsRow"
	UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 4),
		Size = UDim2.new(1, -20, 0, 18),
		Font = Config.Theme.Font,
		TextSize = 13,
		TextColor3 = Config.Theme.TextDim,
		Text = "RESPRAY YOUR SPAWNED VEHICLE",
	}, colorsRow)
	local swatchHolder = UIBuilder.create("Frame", {
		Name = "Swatches",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0, 26),
		Size = UDim2.new(1, -20, 0, 44),
	}, colorsRow)
	UIBuilder.create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
	}, swatchHolder)
	local palette = {
		Color3.fromRGB(196, 40, 40), Color3.fromRGB(240, 127, 18), Color3.fromRGB(255, 196, 37),
		Color3.fromRGB(88, 200, 120), Color3.fromRGB(45, 105, 198), Color3.fromRGB(120, 90, 200),
		Color3.fromRGB(240, 240, 245), Color3.fromRGB(25, 25, 28), Color3.fromRGB(150, 150, 160),
	}
	for _, color in ipairs(palette) do
		local swatch = UIBuilder.create("TextButton", {
			Size = UDim2.new(0, 36, 0, 36),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Text = "",
		}, swatchHolder)
		UIBuilder.corner(swatch, 6)
		swatch.MouseButton1Click:Connect(function()
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local seat = humanoid and humanoid.SeatPart
			local model = seat and seat:FindFirstAncestorOfClass("Model")
			if model and model:GetAttribute("IsVehicle") and model:GetAttribute("OwnerUserId") == player.UserId then
				vehicleRemote:FireServer("Paint", model, color)
			else
				UIBuilder.notify("Sit in your vehicle to respray it", "info")
			end
		end)
	end
end

refreshGaragePage = function()
	local page = pages["Garage"]
	if not page then
		return
	end
	local list = page:FindFirstChild("GarageList")
	if not list then
		return
	end
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") and child.Name ~= "ColorsRow" then
			child:Destroy()
		end
	end

	local garageHint = makeRow(list :: Frame, 40)
	UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 0),
		Size = UDim2.new(1, -20, 1, 0),
		TextSize = 12,
		TextColor3 = Config.Theme.TextDim,
		Text = "H = headlights · L = lock · sit in your car to respray",
	}, garageHint)

	for _, vehicleId in ipairs(ownedVehicles) do
		local definition = VehicleDefinitions.get(vehicleId)
		if definition then
			local row = makeRow(list :: Frame, 64)
			UIBuilder.label({
				Position = UDim2.new(0, 10, 0, 6),
				Size = UDim2.new(0.6, 0, 0, 24),
				Font = Config.Theme.Font,
				TextSize = 16,
				Text = definition.Name,
			}, row)
			UIBuilder.label({
				Position = UDim2.new(0, 10, 0, 32),
				Size = UDim2.new(0.6, 0, 0, 22),
				TextSize = 12,
				TextColor3 = Config.Theme.TextDim,
				Text = definition.Class .. " · top " .. tostring(definition.TopSpeed) .. " mph",
			}, row)
			local spawnButton = UIBuilder.button({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.new(0, 90, 0, 34),
				Text = "SPAWN",
				BackgroundColor3 = Config.Theme.Accent,
				TextColor3 = Color3.fromRGB(20, 20, 20),
			}, row)
			spawnButton.MouseButton1Click:Connect(function()
				vehicleRemote:FireServer("Spawn", vehicleId)
				UIBuilder.playSound("MenuClick")
			end)
			local despawnButton = UIBuilder.button({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -108, 0.5, 0),
				Size = UDim2.new(0, 90, 0, 34),
				Text = "STORE",
				BackgroundColor3 = Config.Theme.PanelLight,
			}, row)
			despawnButton.MouseButton1Click:Connect(function()
				local character = player.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				local seat = humanoid and humanoid.SeatPart
				local model = seat and seat:FindFirstAncestorOfClass("Model")
				if model and model:GetAttribute("IsVehicle") then
					vehicleRemote:FireServer("Despawn", model)
				else
					UIBuilder.notify("Sit in the vehicle you want to store", "info")
				end
			end)
		end
	end
end

local function buildBankPage(page: Frame)
	local infoLabel = UIBuilder.label({
		Position = UDim2.new(0, 4, 0, 0),
		Size = UDim2.new(1, -8, 0, 24),
		Font = Config.Theme.Font,
		TextSize = 16,
		Text = "Loading balances…",
	}, page)
	infoLabel.Name = "Balances"

	local amountBox = UIBuilder.create("TextBox", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = Config.Theme.PanelLight,
		TextColor3 = Config.Theme.Text,
		Font = Config.Theme.Font,
		TextSize = 18,
		PlaceholderText = "Enter amount…",
		Text = "",
		ClearTextOnFocus = false,
	}, page) :: TextBox
	UIBuilder.corner(amountBox, 6)

	local quickRow = UIBuilder.create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 36),
	}, page)
	UIBuilder.create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
	}, quickRow)
	for _, amount in ipairs({ 100, 500, 1000, 5000 }) do
		local quick = UIBuilder.button({
			Size = UDim2.new(0.25, -6, 1, 0),
			Text = "$" .. amount,
			BackgroundColor3 = Config.Theme.PanelLight,
		}, quickRow)
		quick.MouseButton1Click:Connect(function()
			amountBox.Text = tostring(amount)
		end)
	end

	local buttonRow = UIBuilder.create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 44),
	}, page)
	UIBuilder.create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
	}, buttonRow)

	local depositButton = UIBuilder.button({
		Size = UDim2.new(0.5, -3, 1, 0),
		Text = "DEPOSIT",
		BackgroundColor3 = Config.Theme.Success,
		TextColor3 = Color3.fromRGB(15, 25, 18),
	}, buttonRow)
	depositButton.MouseButton1Click:Connect(function()
		local amount = tonumber(amountBox.Text)
		if not amount then
			UIBuilder.notify("Enter a valid amount", "error")
			return
		end
		local ok, message = economyQuery:InvokeServer("Deposit", amount)
		UIBuilder.notify(message, ok and "success" or "error")
	end)

	local withdrawButton = UIBuilder.button({
		Size = UDim2.new(0.5, -3, 1, 0),
		Text = "WITHDRAW",
		BackgroundColor3 = Config.Theme.AccentAlt,
		TextColor3 = Color3.fromRGB(15, 22, 30),
	}, buttonRow)
	withdrawButton.MouseButton1Click:Connect(function()
		local amount = tonumber(amountBox.Text)
		if not amount then
			UIBuilder.notify("Enter a valid amount", "error")
			return
		end
		local ok, message = economyQuery:InvokeServer("Withdraw", amount)
		UIBuilder.notify(message, ok and "success" or "error")
	end)

	local hint = UIBuilder.label({
		Position = UDim2.new(0, 4, 0, 140),
		Size = UDim2.new(1, -8, 0, 60),
		TextSize = 12,
		TextColor3 = Config.Theme.TextDim,
		TextWrapped = true,
		Text = "ATMs around the map open this window. You can also pay other players from the Players tab, or drop cash with /drop later.",
	}, page)
end

refreshBankPage = function()
	local page = pages["Bank"]
	if not page then
		return
	end
	local label = page:FindFirstChild("Balances")
	if label and label:IsA("TextLabel") then
		local ok, data = economyQuery:InvokeServer("Balances")
		if ok and type(data) == "table" then
			label.Text = "CASH " .. Util.formatMoney(data.Cash) .. "   ·   BANK " .. Util.formatMoney(data.Bank)
		end
	end
end

local function wardrobeRow(list: Frame, title: string, price: number, owned: boolean, actionText: string, onAction: () -> ())
	local row = makeRow(list, 52)
	UIBuilder.label({
		Position = UDim2.new(0, 10, 0.5, -11),
		Size = UDim2.new(0.6, 0, 0, 22),
		Font = Config.Theme.Font,
		TextSize = 14,
		Text = title .. (price > 0 and ("   ·   $" .. price) or ""),
	}, row)
	local button = UIBuilder.button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, 110, 0, 34),
		Text = actionText,
		BackgroundColor3 = owned and Config.Theme.Accent or Config.Theme.PanelLight,
		TextColor3 = owned and Color3.fromRGB(20, 20, 20) or Config.Theme.Text,
	}, row)
	button.MouseButton1Click:Connect(onAction)
end

local function buildWardrobePage(page: Frame)
	local list = UIBuilder.scrollingFrame({ Size = UDim2.new(1, 0, 1, 0) }, page)
	list.Name = "WardrobeList"

	local sectionLabel = UIBuilder.label({
		Position = UDim2.new(0, 4, 0, 0),
		Size = UDim2.new(1, -8, 0, 22),
		Font = Config.Theme.Font,
		TextSize = 13,
		TextColor3 = Config.Theme.TextDim,
		Text = "SKIN TONE",
		LayoutOrder = 0,
	}, list :: Frame)

	for index, tone in ipairs(ClothingDefinitions.SkinTones) do
		local row = makeRow(list :: Frame, 40)
		row.LayoutOrder = index
		local swatch = UIBuilder.create("Frame", {
			Position = UDim2.new(0, 10, 0.5, -11),
			Size = UDim2.new(0, 22, 0, 22),
			BackgroundColor3 = tone.Color,
			BorderSizePixel = 0,
		}, row)
		UIBuilder.corner(swatch, 11)
		UIBuilder.label({
			Position = UDim2.new(0, 44, 0.5, -11),
			Size = UDim2.new(0.6, 0, 0, 22),
			Font = Config.Theme.Font,
			TextSize = 14,
			Text = tone.Name,
		}, row)
		local button = UIBuilder.button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0, 110, 0, 30),
			Text = "APPLY",
		}, row)
		button.MouseButton1Click:Connect(function()
			characterRemote:FireServer("Skin", index)
			UIBuilder.notify("Skin tone applied", "success")
		end)
	end
end

refreshWardrobePage = function()
	local page = pages["Wardrobe"]
	if not page then
		return
	end
	local list = page:FindFirstChild("WardrobeList")
	if not list then
		return
	end
	-- clear dynamic rows (skin tone section stays, index <= #SkinTones + 1 label)
	local children: {Instance} = {}
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then
			table.insert(children, child)
		end
	end
	for _, child in ipairs(children) do
		child:Destroy()
	end

	local hairLabel = UIBuilder.label({
		Position = UDim2.new(0, 4, 0, 0),
		Size = UDim2.new(1, -8, 0, 22),
		Font = Config.Theme.Font,
		TextSize = 13,
		TextColor3 = Config.Theme.TextDim,
		Text = "HAIRCUTS (barber)",
		LayoutOrder = 50,
	}, list)
	local hairOrder = 51
	for _, hair in ipairs(ClothingDefinitions.Hairstyles) do
		wardrobeRow(list :: Frame, hair.Name, hair.Price, false, "BUY+SET", function()
			characterRemote:FireServer("Buy", hair.Id)
			task.wait(0.1)
			characterRemote:FireServer("Hair", hair.Id)
			UIBuilder.notify("Haircut changed", "success")
		end)
		local row = list:GetChildren()[#list:GetChildren()]
		if row and row:IsA("Frame") then
			row.LayoutOrder = hairOrder
			hairOrder += 1
		end
	end

	local colorLabel = UIBuilder.label({
		Position = UDim2.new(0, 4, 0, 0),
		Size = UDim2.new(1, -8, 0, 22),
		Font = Config.Theme.Font,
		TextSize = 13,
		TextColor3 = Config.Theme.TextDim,
		Text = "HAIR COLOUR",
		LayoutOrder = 90,
	}, list)
	local colorOrder = 91
	for index, colorDef in ipairs(ClothingDefinitions.HairColors) do
		local row = makeRow(list :: Frame, 36)
		row.LayoutOrder = colorOrder
		colorOrder += 1
		local swatch = UIBuilder.create("Frame", {
			Position = UDim2.new(0, 10, 0.5, -9),
			Size = UDim2.new(0, 18, 0, 18),
			BackgroundColor3 = colorDef.Color,
			BorderSizePixel = 0,
		}, row)
		UIBuilder.corner(swatch, 9)
		UIBuilder.label({
			Position = UDim2.new(0, 40, 0.5, -10),
			Size = UDim2.new(0.6, 0, 0, 20),
			Font = Config.Theme.Font,
			TextSize = 13,
			Text = colorDef.Name,
		}, row)
		local button = UIBuilder.button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0, 110, 0, 28),
			Text = "APPLY",
		}, row)
		button.MouseButton1Click:Connect(function()
			characterRemote:FireServer("HairColor", index)
		end)
	end

	local clothingLabel = UIBuilder.label({
		Position = UDim2.new(0, 4, 0, 0),
		Size = UDim2.new(1, -8, 0, 22),
		Font = Config.Theme.Font,
		TextSize = 13,
		TextColor3 = Config.Theme.TextDim,
		Text = "CLOTHING (clothing store)",
		LayoutOrder = 130,
	}, list)
	local clothingOrder = 131
	for _, item in ipairs(ClothingDefinitions.getAll()) do
		if item.Type == "Accessory" and item.Kind == "Trainers" then
			continue
		end
		wardrobeRow(list :: Frame, item.Name .. "  (" .. item.Type .. ")", item.Price, false, "BUY+WEAR", function()
			characterRemote:FireServer("Buy", item.Id)
			task.wait(0.1)
			characterRemote:FireServer("Wear", item.Id)
			UIBuilder.notify(item.Name .. " equipped", "success")
		end)
		local row = list:GetChildren()[#list:GetChildren()]
		if row and row:IsA("Frame") then
			row.LayoutOrder = clothingOrder
			clothingOrder += 1
		end
	end
end

local function buildShopPage(page: Frame)
	local list = UIBuilder.scrollingFrame({ Size = UDim2.new(1, 0, 1, 0) }, page)
	list.Name = "ShopList"
end

refreshShopPage = function()
	local page = pages["Shop"]
	if not page then
		return
	end
	local list = page:FindFirstChild("ShopList")
	if not list then
		return
	end
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end

	local function addHeading(text: string, order: number)
		local label = UIBuilder.label({
			Position = UDim2.new(0, 4, 0, 0),
			Size = UDim2.new(1, -8, 0, 22),
			Font = Config.Theme.Font,
			TextSize = 13,
			TextColor3 = Config.Theme.TextDim,
			Text = text,
			LayoutOrder = order,
		}, list)
	end

	if currentShopKey == "GunShop" then
		addHeading("SIDEARMS", 0)
		local order = 1
		for _, weapon in ipairs(WeaponDefinitions.getByCategory("Pistol")) do
			wardrobeRow(list :: Frame, weapon.Name, weapon.Price, false, "BUY", function()
				local ok, message = shopQuery:InvokeServer("Weapon", weapon.Id)
				UIBuilder.notify(message, ok and "success" or "error")
			end)
			local row = list:GetChildren()[#list:GetChildren()]
			if row and row:IsA("Frame") then
				row.LayoutOrder = order
				order += 1
			end
		end
		addHeading("SHOTGUNS", 50)
		order = 51
		for _, weapon in ipairs(WeaponDefinitions.getByCategory("Shotgun")) do
			wardrobeRow(list :: Frame, weapon.Name, weapon.Price, false, "BUY", function()
				local ok, message = shopQuery:InvokeServer("Weapon", weapon.Id)
				UIBuilder.notify(message, ok and "success" or "error")
			end)
			local row = list:GetChildren()[#list:GetChildren()]
			if row and row:IsA("Frame") then
				row.LayoutOrder = order
				order += 1
			end
		end
		addHeading("SMGs", 90)
		order = 91
		for _, weapon in ipairs(WeaponDefinitions.getByCategory("SMG")) do
			wardrobeRow(list :: Frame, weapon.Name, weapon.Price, false, "BUY", function()
				local ok, message = shopQuery:InvokeServer("Weapon", weapon.Id)
				UIBuilder.notify(message, ok and "success" or "error")
			end)
			local row = list:GetChildren()[#list:GetChildren()]
			if row and row:IsA("Frame") then
				row.LayoutOrder = order
				order += 1
			end
		end
		addHeading("RIFLES", 130)
		order = 131
		for _, weapon in ipairs(WeaponDefinitions.getByCategory("Rifle")) do
			wardrobeRow(list :: Frame, weapon.Name, weapon.Price, false, "BUY", function()
				local ok, message = shopQuery:InvokeServer("Weapon", weapon.Id)
				UIBuilder.notify(message, ok and "success" or "error")
			end)
			local row = list:GetChildren()[#list:GetChildren()]
			if row and row:IsA("Frame") then
				row.LayoutOrder = order
				order += 1
			end
		end
		addHeading("MELEE", 170)
		order = 171
		for _, weapon in ipairs(WeaponDefinitions.getByCategory("Melee")) do
			if weapon.Id == "melee_fists" then
				continue
			end
			wardrobeRow(list :: Frame, weapon.Name, weapon.Price, false, "BUY", function()
				local ok, message = shopQuery:InvokeServer("Weapon", weapon.Id)
				UIBuilder.notify(message, ok and "success" or "error")
			end)
			local row = list:GetChildren()[#list:GetChildren()]
			if row and row:IsA("Frame") then
				row.LayoutOrder = order
				order += 1
			end
		end
	elseif currentShopKey == "ConvenienceStore" then
		addHeading("CORNER SHOP", 0)
		local order = 1
		for _, item in ipairs(ItemDefinitions.getAll()) do
			wardrobeRow(list :: Frame, item.Icon .. " " .. item.Name, item.Price, false, "BUY", function()
				local ok, message = shopQuery:InvokeServer("Item", item.Id)
				UIBuilder.notify(message, ok and "success" or "error")
			end)
			local row = list:GetChildren()[#list:GetChildren()]
			if row and row:IsA("Frame") then
				row.LayoutOrder = order
				order += 1
			end
		end
	end
end

local function buildPlayersPage(page: Frame)
	local list = UIBuilder.scrollingFrame({ Size = UDim2.new(1, 0, 1, 0) }, page)
	list.Name = "PlayersList"
end

refreshPlayersPage = function()
	local page = pages["Players"]
	if not page then
		return
	end
	local list = page:FindFirstChild("PlayersList")
	if not list then
		return
	end
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			local row = makeRow(list :: Frame, 52)
			UIBuilder.label({
				Position = UDim2.new(0, 10, 0.5, -11),
				Size = UDim2.new(0.55, 0, 0, 22),
				Font = Config.Theme.Font,
				TextSize = 14,
				Text = other.DisplayName .. " (@" .. other.Name .. ")",
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, row)

			local payButton = UIBuilder.button({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.new(0, 80, 0, 34),
				Text = "PAY",
				BackgroundColor3 = Config.Theme.Success,
				TextColor3 = Color3.fromRGB(15, 25, 18),
			}, row)
			payButton.MouseButton1Click:Connect(function()
				Menus.promptCash(other.Name)
			end)

			local tradeButton = UIBuilder.button({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -98, 0.5, 0),
				Size = UDim2.new(0, 80, 0, 34),
				Text = "TRADE",
			}, row)
			tradeButton.MouseButton1Click:Connect(function()
				interactionRemote:FireServer("TradeRequest", other.Name)
			end)
		end
	end
end

local function buildSettingsPage(page: Frame)
	local list = UIBuilder.scrollingFrame({ Size = UDim2.new(1, 0, 1, 0) }, page)

	local keysRow = makeRow(list :: Frame, 200)
	keysRow.Name = "KeysRow"
	UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 8),
		Size = UDim2.new(1, -20, 0, 20),
		Font = Config.Theme.Font,
		TextSize = 14,
		TextColor3 = Config.Theme.Accent,
		Text = "CONTROLS",
	}, keysRow)
	UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 32),
		Size = UDim2.new(1, -20, 1, -40),
		TextSize = 13,
		TextWrapped = true,
		TextColor3 = Config.Theme.TextDim,
		Text = "M1 — punch / fire\nF — heavy punch\nC (hold) — block\nQ — dodge\nR — reload\nTAB — this menu\nM — inventory\nH — headlights (in car)\nL — lock/unlock your cars\nE — interact with prompts",
	}, keysRow)
end

-- ================================================================ trade UI

local function buildTradeFrame()
	local gui = UIBuilder.getRoot()
	local frame = UIBuilder.panel({
		Name = "TradeWindow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 620, 0, 420),
		BackgroundColor3 = Config.Theme.Background,
		Visible = false,
		ZIndex = 20,
	}, gui)
	tradeFrame = frame
	UIBuilder.stroke(frame, Config.Theme.Accent, 1)

	local title = UIBuilder.label({
		Position = UDim2.new(0, 16, 0, 10),
		Size = UDim2.new(1, -32, 0, 26),
		Font = Config.Theme.Font,
		TextSize = 18,
		Text = "TRADE",
	}, frame)

	local theirPanel = UIBuilder.panel({
		Position = UDim2.new(0, 16, 0, 44),
		Size = UDim2.new(0.48, -16, 0, 110),
		BackgroundColor3 = Config.Theme.Panel,
	}, frame)
	UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 6),
		Size = UDim2.new(1, -20, 0, 20),
		Font = Config.Theme.Font,
		TextSize = 13,
		TextColor3 = Config.Theme.TextDim,
		Text = "THEIR OFFER",
	}, theirPanel)
	tradeTheirSummary = UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 30),
		Size = UDim2.new(1, -20, 1, -40),
		TextSize = 13,
		TextWrapped = true,
		Text = "—",
	}, theirPanel)

	local myPanel = UIBuilder.panel({
		Position = UDim2.new(0.52, 0, 0, 44),
		Size = UDim2.new(0.48, -16, 0, 110),
		BackgroundColor3 = Config.Theme.Panel,
	}, frame)
	UIBuilder.label({
		Position = UDim2.new(0, 10, 0, 6),
		Size = UDim2.new(1, -20, 0, 20),
		Font = Config.Theme.Font,
		TextSize = 13,
		TextColor3 = Config.Theme.TextDim,
		Text = "YOUR CASH OFFER",
	}, myPanel)
	tradeMyCashBox = UIBuilder.create("TextBox", {
		Position = UDim2.new(0, 10, 0, 30),
		Size = UDim2.new(1, -20, 0, 36),
		BackgroundColor3 = Config.Theme.PanelLight,
		TextColor3 = Config.Theme.Text,
		Font = Config.Theme.Font,
		TextSize = 16,
		PlaceholderText = "Cash amount…",
		Text = "",
		ClearTextOnFocus = false,
	}, myPanel) :: TextBox
	tradeMyCashBox:GetPropertyChangedSignal("Text"):Connect(function()
		local amount = tonumber(tradeMyCashBox.Text) or 0
		interactionRemote:FireServer("TradeUpdate", {}, amount)
	end)

	local itemList = UIBuilder.scrollingFrame({
		Position = UDim2.new(0, 16, 0, 166),
		Size = UDim2.new(1, -32, 1, -230),
	}, frame)
	itemList.Name = "TradeItems"

	local readyButton = UIBuilder.button({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -14),
		Size = UDim2.new(0.4, -8, 0, 42),
		Text = "READY",
		BackgroundColor3 = Config.Theme.Success,
		TextColor3 = Color3.fromRGB(15, 25, 18),
	}, frame)
	readyButton.MouseButton1Click:Connect(function()
		local items: {[string]: number} = {}
		for itemId, _ in pairs(tradeMySelection) do
			for _, entry in ipairs(inventoryData.Items) do
				if entry.Id == itemId then
					items[itemId] = entry.Count
				end
			end
		end
		local cash = tonumber(tradeMyCashBox.Text) or 0
		interactionRemote:FireServer("TradeUpdate", items, cash)
		interactionRemote:FireServer("TradeReady")
	end)

	local cancelButton = UIBuilder.button({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -14),
		Size = UDim2.new(0.4, -8, 0, 42),
		Text = "CANCEL",
		BackgroundColor3 = Config.Theme.Danger,
	}, frame)
	cancelButton.MouseButton1Click:Connect(function()
		interactionRemote:FireServer("TradeCancel")
		Menus.closeTrade()
	end)
end

function Menus.openTrade(partnerName: string)
	tradePartner = partnerName
	tradeMySelection = {}
	if not tradeFrame then
		buildTradeFrame()
	end
	local title = tradeFrame:FindFirstChildOfClass("TextLabel")
	if title then
		title.Text = "TRADE WITH @" .. string.upper(partnerName)
	end
	if tradeFrame then
		tradeFrame.Visible = true
	end
	Menus.refreshTradeItems()
end

function Menus.closeTrade()
	tradePartner = nil
	tradeMySelection = {}
	if tradeFrame then
		tradeFrame.Visible = false
	end
end

function Menus.refreshTradeItems()
	if not tradeFrame then
		return
	end
	local list = tradeFrame:FindFirstChild("TradeItems")
	if not list or not list:IsA("ScrollingFrame") then
		return
	end
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for _, entry in ipairs(inventoryData.Items) do
		local item = ItemDefinitions.get(entry.Id)
		local weapon = WeaponDefinitions.get(entry.Id)
		local name = item and item.Name or (weapon and weapon.Name or entry.Id)
		local row = makeRow(list, 40)
		local selected = tradeMySelection[entry.Id] == true
		row.BackgroundColor3 = selected and Color3.fromRGB(50, 90, 60) or Config.Theme.PanelLight
		UIBuilder.label({
			Position = UDim2.new(0, 10, 0.5, -10),
			Size = UDim2.new(0.8, 0, 0, 20),
			Font = Config.Theme.Font,
			TextSize = 13,
			Text = name .. (entry.Count > 1 and (" x" .. entry.Count) or ""),
		}, row)
		row.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				tradeMySelection[entry.Id] = not tradeMySelection[entry.Id]
				Menus.refreshTradeItems()
				local items: {[string]: number} = {}
				for itemId, _ in pairs(tradeMySelection) do
					for _, e in ipairs(inventoryData.Items) do
						if e.Id == itemId then
							items[itemId] = e.Count
						end
					end
				end
				local cash = tonumber(tradeMyCashBox and tradeMyCashBox.Text or "0") or 0
				interactionRemote:FireServer("TradeUpdate", items, cash)
			end
		end)
	end
end

function Menus.incomingTrade(fromName: string)
	local gui = UIBuilder.getRoot()
	local existing = gui:FindFirstChild("TradeRequestPrompt")
	if existing then
		existing:Destroy()
	end
	local prompt = UIBuilder.panel({
		Name = "TradeRequestPrompt",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 120),
		Size = UDim2.new(0, 340, 0, 100),
		BackgroundColor3 = Config.Theme.Background,
		ZIndex = 30,
	}, gui)
	UIBuilder.stroke(prompt, Config.Theme.Accent, 1)
	UIBuilder.label({
		Position = UDim2.new(0, 12, 0, 8),
		Size = UDim2.new(1, -24, 0, 30),
		Font = Config.Theme.Font,
		TextSize = 15,
		Text = "@" .. fromName .. " wants to trade",
	}, prompt)
	local accept = UIBuilder.button({
		Position = UDim2.new(0, 12, 0, 48),
		Size = UDim2.new(0.5, -18, 0, 38),
		Text = "ACCEPT",
		BackgroundColor3 = Config.Theme.Success,
		TextColor3 = Color3.fromRGB(15, 25, 18),
	}, prompt)
	accept.MouseButton1Click:Connect(function()
		interactionRemote:FireServer("TradeAccept")
		prompt:Destroy()
	end)
	local decline = UIBuilder.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 48),
		Size = UDim2.new(0.5, -18, 0, 38),
		Text = "DECLINE",
		BackgroundColor3 = Config.Theme.Danger,
	}, prompt)
	decline.MouseButton1Click:Connect(function()
		interactionRemote:FireServer("TradeDecline")
		prompt:Destroy()
	end)
end

function Menus.promptCash(targetName: string)
	local gui = UIBuilder.getRoot()
	local existing = gui:FindFirstChild("CashPrompt")
	if existing then
		existing:Destroy()
	end
	local prompt = UIBuilder.panel({
		Name = "CashPrompt",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 320, 0, 150),
		BackgroundColor3 = Config.Theme.Background,
		ZIndex = 30,
	}, gui)
	UIBuilder.stroke(prompt, Config.Theme.Accent, 1)
	UIBuilder.label({
		Position = UDim2.new(0, 12, 0, 10),
		Size = UDim2.new(1, -24, 0, 26),
		Font = Config.Theme.Font,
		TextSize = 15,
		Text = "Pay @" .. targetName,
	}, prompt)
	local box = UIBuilder.create("TextBox", {
		Position = UDim2.new(0, 12, 0, 44),
		Size = UDim2.new(1, -24, 0, 38),
		BackgroundColor3 = Config.Theme.PanelLight,
		TextColor3 = Config.Theme.Text,
		Font = Config.Theme.Font,
		TextSize = 16,
		PlaceholderText = "Amount…",
		Text = "",
		ClearTextOnFocus = false,
	}, prompt) :: TextBox
	local send = UIBuilder.button({
		Position = UDim2.new(0, 12, 0, 94),
		Size = UDim2.new(0.5, -18, 0, 38),
		Text = "SEND",
		BackgroundColor3 = Config.Theme.Success,
		TextColor3 = Color3.fromRGB(15, 25, 18),
	}, prompt)
	send.MouseButton1Click:Connect(function()
		local amount = tonumber(box.Text)
		if amount and amount > 0 then
			interactionRemote:FireServer("Give", targetName, amount)
		end
		prompt:Destroy()
	end)
	local cancel = UIBuilder.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 94),
		Size = UDim2.new(0.5, -18, 0, 38),
		Text = "CANCEL",
		BackgroundColor3 = Config.Theme.PanelLight,
	}, prompt)
	cancel.MouseButton1Click:Connect(function()
		prompt:Destroy()
	end)
end

-- ================================================================ scaffold build

local function buildWindow()
	local gui = UIBuilder.getRoot()

	window = UIBuilder.panel({
		Name = "NeighboursMenu",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 640, 0, 460),
		BackgroundColor3 = Config.Theme.Background,
		Visible = false,
		ZIndex = 10,
	}, gui) :: Frame
	UIBuilder.stroke(window, Config.Theme.Accent, 1)

	local title = UIBuilder.label({
		Position = UDim2.new(0, 16, 0, 10),
		Size = UDim2.new(1, -32, 0, 28),
		Font = Config.Theme.Font,
		TextSize = 20,
		TextColor3 = Config.Theme.Accent,
		Text = Config.GameName,
	}, window)

	local closeButton = UIBuilder.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		Size = UDim2.new(0, 30, 0, 30),
		Text = "✕",
		BackgroundColor3 = Config.Theme.PanelLight,
	}, window)
	closeButton.MouseButton1Click:Connect(function()
		window.Visible = false
	end)

	local tabBar = UIBuilder.create("Frame", {
		Name = "TabBar",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 0, 46),
		Size = UDim2.new(1, -24, 0, 34),
	}, window)
	UIBuilder.create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 4),
	}, tabBar)

	local content = UIBuilder.create("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 0, 88),
		Size = UDim2.new(1, -24, 1, -100),
	}, window)

	local tabDefs = {
		{ "Inventory", "INVENTORY" },
		{ "Garage", "GARAGE" },
		{ "Bank", "BANK" },
		{ "Wardrobe", "WARDROBE" },
		{ "Shop", "SHOP" },
		{ "Players", "PLAYERS" },
		{ "Settings", "SETTINGS" },
	}

	for index, def in ipairs(tabDefs) do
		local tabButton = UIBuilder.button({
			Size = UDim2.new(0, (640 - 24) / #tabDefs - 4, 1, 0),
			Text = def[2],
			BackgroundColor3 = Config.Theme.Panel,
			TextColor3 = Config.Theme.TextDim,
			TextSize = 12,
		}, tabBar)
		tabButtons[def[1]] = tabButton

		local page = UIBuilder.create("Frame", {
			Name = def[1] .. "Page",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 0),
			Visible = false,
		}, content)
		pages[def[1]] = page

		tabButton.MouseButton1Click:Connect(function()
			UIBuilder.playSound("MenuClick")
			setPage(def[1])
		end)

		if def[1] == "Inventory" then
			buildInventoryPage(page)
		elseif def[1] == "Garage" then
			buildGaragePage(page)
		elseif def[1] == "Bank" then
			buildBankPage(page)
		elseif def[1] == "Wardrobe" then
			buildWardrobePage(page)
		elseif def[1] == "Shop" then
			buildShopPage(page)
		elseif def[1] == "Players" then
			buildPlayersPage(page)
		elseif def[1] == "Settings" then
			buildSettingsPage(page)
		end
	end
end

-- ================================================================ public data hooks

function Menus.updateInventory(data: any)
	if type(data) ~= "table" then
		return
	end
	inventoryData = {
		Items = data.Items or {},
		Ammo = data.Ammo or { Light = 0, Shell = 0 },
		Equipped = data.Equipped,
		Mag = data.Mag,
	}
	refreshInventoryPage()
	if currentPage == "Garage" then
		refreshGaragePage()
	end
end

function Menus.updateProfile(data: any)
	if type(data) ~= "table" then
		return
	end
	ownedVehicles = data.OwnedVehicles or {}
	vehicleColors = data.VehicleColors or {}
	if currentPage == "Garage" then
		refreshGaragePage()
	end
end

-- ================================================================ lifecycle

function Menus.start(_controllers: {[string]: any})
	UIBuilder = _controllers["UIBuilder"]
	interactionRemote = Remotes.getEvent("Interaction") :: RemoteEvent
	vehicleRemote = Remotes.getEvent("Vehicle") :: RemoteEvent
	inventoryRemote = Remotes.getEvent("Inventory") :: RemoteEvent
	economyQuery = Remotes.getFunction("EconomyQuery") :: RemoteFunction
	shopQuery = Remotes.getFunction("Shop") :: RemoteFunction
	characterRemote = Remotes.getEvent("CharacterCustom") :: RemoteEvent

	buildWindow()

	-- refresh the shop / wardrobe when opened via HUD events
	local hudRemote = Remotes.getEvent("HUDState") :: RemoteEvent
	hudRemote.OnClientEvent:Connect(function(kind, a)
		if kind == "OpenShop" then
			refreshShopPage()
		elseif kind == "OpenGarage" then
			refreshGaragePage()
		end
	end)

	-- profile data arrives via HUDState; mirror it for the garage
	hudRemote.OnClientEvent:Connect(function(kind, data)
		if kind == "Profile" and type(data) == "table" then
			Menus.updateProfile(data)
		end
	end)

	-- live trade state from the server
	interactionRemote.OnClientEvent:Connect(function(kind, state)
		if kind == "TradeState" and type(state) == "table" and tradeFrame and tradeFrame.Visible then
			if tradeTheirSummary then
				local theirItems: {[string]: number} = state.YourSide == "From" and (state.ToItems or {}) or (state.FromItems or {})
				local theirCash = state.YourSide == "From" and (state.ToCash or 0) or (state.FromCash or 0)
				local theirReady = state.YourSide == "From" and (state.ToReady or false) or (state.FromReady or false)
				local parts: {string} = {}
				for itemId, count in pairs(theirItems) do
					table.insert(parts, tostring(count) .. "x " .. itemId)
				end
				if theirCash > 0 then
					table.insert(parts, "$" .. theirCash)
				end
				local text = #parts > 0 and table.concat(parts, ", ") or "—"
				if theirReady then
					text ..= "   ✔ READY"
				end
				tradeTheirSummary.Text = text
			end
		end
	end)
end

return Menus
]========] },
}

local created, updated, folders = 0, 0, 0

local function ensurePath(parts)
	local current = game
	for _, part in ipairs(parts) do
		local nextInst = current:FindFirstChild(part)
		if not nextInst then
			nextInst = Instance.new("Folder")
			nextInst.Name = part
			nextInst.Parent = current
			folders += 1
		end
		current = nextInst
	end
	return current
end

for _, entry in ipairs(BUILD) do
	local container = ensurePath(entry.parent)
	local existing = container:FindFirstChild(entry.name)
	if existing and existing.ClassName ~= entry.class then
		existing:Destroy()
		existing = nil
	end
	if not existing then
		local inst = Instance.new(entry.class)
		inst.Name = entry.name
		inst.Parent = container
		if entry.src then
			inst.Source = entry.src
		end
		created += 1
	elseif entry.src and existing.Source ~= entry.src then
		existing.Source = entry.src
		updated += 1
	end
end

print(("[Neighbours] Installer done: %d created, %d updated, %d folders ensured."):format(created, updated, folders))
print("[Neighbours] Next: Game Settings > Security > Enable Studio Access to API Services, then press Play.")
