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
