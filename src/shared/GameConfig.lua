--[[
	GameConfig.lua
	Every tunable number in the game lives here. Designers edit this file only.
]]

local GameConfig = {}

GameConfig.Combat = {
	BaseWalkSpeed = 22,
	BlockWalkSpeed = 10,

	M1Damage = { 5, 5, 6, 10 },
	M1Windup = { 0.10, 0.10, 0.12, 0.20 },
	M1Range = 7.5,
	M1ComboReset = 1.6,

	M2Damage = 14,
	M2Windup = 0.35,
	M2Range = 8.5,
	M2Cooldown = 6,
	M2Stun = 1.6,

	BlockMultiplier = 0.22,
	BlockBreakStun = 2.2,

	DashSpeed = 92,
	DashDuration = 0.22,
	DashCooldown = 1.4,

	FinisherLauncherUp = 95,
	FinisherSlamDown = 120,

	KnockbackPower = 45,
	HitStun = 0.45,
}

GameConfig.Meter = {
	Max = 100,
	OnDeal = 0.45,
	OnTake = 0.30,
	ComboBonus = 0.02,
}

GameConfig.Ultimate = {
	Name = "WORLD SHATTER",
	Key = Enum.KeyCode.G,
	ChargeTime = 2.4,
	Radius = 260,
	Damage = 65,
	RagdollTime = 4,
	FlingPower = 340,
	MaxPartsDestroyed = 450,
	MaxPartSize = 90,
}

GameConfig.Colors = {
	Primary = Color3.fromRGB(255, 85, 85),
	Secondary = Color3.fromRGB(138, 92, 255),
	Ultimate = Color3.fromRGB(255, 150, 40),
	Shockwave = Color3.fromRGB(255, 120, 90),
	Hit = Color3.fromRGB(255, 240, 130),
	Crit = Color3.fromRGB(255, 70, 70),
	Beam = Color3.fromRGB(160, 120, 255),
	UIBackground = Color3.fromRGB(12, 12, 18),
	UIStroke = Color3.fromRGB(255, 255, 255),
	Health = Color3.fromRGB(90, 220, 120),
	HealthLow = Color3.fromRGB(235, 70, 70),
}

GameConfig.Sounds = {
	Punch = "rbxasset://sounds/swordslash.wav",
	Heavy = "rbxasset://sounds/swordlunge.wav",
	Hit = "rbxasset://sounds/snap.mp3",
	UI = "rbxasset://sounds/electronicpingshort.wav",
	Click = "rbxasset://sounds/button.wav",
	Explosion = "rbxassetid://165969964",
	UltimateRoar = "rbxassetid://9120386436",
}

GameConfig.CharacterBlacklist = { "Baseplate", "SpawnLocation" }

return GameConfig
