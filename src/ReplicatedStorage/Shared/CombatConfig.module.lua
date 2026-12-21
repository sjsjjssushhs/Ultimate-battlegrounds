local CombatConfig = {}

CombatConfig.RequestRateLimit = 30
CombatConfig.ComboResetWindow = 0.9

CombatConfig.Combo = {
	{
		Animation = "Punch1",
		Duration = 0.34,
		HitTime = 0.11,
		Damage = 7,
		Range = 4.2,
		Arc = 0.2,
		Knockback = 9,
		HitStun = 0.18,
	},
	{
		Animation = "Punch2",
		Duration = 0.36,
		HitTime = 0.12,
		Damage = 9,
		Range = 4.3,
		Arc = 0.15,
		Knockback = 12,
		HitStun = 0.2,
	},
	{
		Animation = "Punch3",
		Duration = 0.42,
		HitTime = 0.15,
		Damage = 12,
		Range = 4.5,
		Arc = 0.1,
		Knockback = 17,
		HitStun = 0.26,
	},
	{
		Animation = "Punch4",
		Duration = 0.58,
		HitTime = 0.2,
		Damage = 18,
		Range = 5,
		Arc = 0.05,
		Knockback = 32,
		HitStun = 0.55,
	},
}

CombatConfig.Dash = {
	Cooldown = 1.1,
	Duration = 0.22,
	Speed = 44,
}

CombatConfig.Block = {
	DamageMultiplier = 0.15,
}

CombatConfig.Abilities = {
	Uppercut = {
		Slot = 1,
		Key = "1",
		Name = "Uppercut",
		Animation = "Uppercut",
		Cooldown = 6,
		Duration = 0.55,
		HitTime = 0.2,
		Damage = 18,
		Range = 4.6,
		Arc = 0.05,
		Knockback = 13,
		Upward = 34,
		HitStun = 0.65,
	},
	Downslam = {
		Slot = 2,
		Key = "2",
		Name = "Downslam",
		Animation = "Downslam",
		Cooldown = 8,
		Duration = 0.7,
		HitTime = 0.38,
		Damage = 24,
		Radius = 5.5,
		Knockback = 22,
		Upward = 10,
		HitStun = 0.5,
	},
	Shockwave = {
		Slot = 3,
		Key = "3",
		Name = "Shockwave",
		Animation = "Shockwave",
		Cooldown = 10,
		Duration = 0.65,
		HitTime = 0.24,
		Damage = 16,
		Radius = 7.5,
		Knockback = 26,
		Upward = 12,
		HitStun = 0.45,
	},
	Finisher = {
		Slot = 4,
		Key = "4",
		Name = "Finisher",
		Animation = "Finisher",
		Cooldown = 12,
		Duration = 0.75,
		HitTime = 0.28,
		Damage = 35,
		Range = 5.2,
		Arc = 0,
		Knockback = 42,
		Upward = 16,
		HitStun = 0.85,
	},
}

CombatConfig.AbilityOrder = {
	"Uppercut",
	"Downslam",
	"Shockwave",
	"Finisher",
}

return CombatConfig
