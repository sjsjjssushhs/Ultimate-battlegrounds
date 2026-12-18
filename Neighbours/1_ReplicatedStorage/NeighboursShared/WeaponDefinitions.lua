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
