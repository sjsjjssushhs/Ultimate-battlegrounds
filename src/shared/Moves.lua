--[[
	Moves.lua
	Data-driven move definitions. The client reads these for cooldowns/keybinds,
	the server reads them for damage/validation, VFX reads them for styling.
]]

local GameConfig = require(script.Parent.GameConfig)

local Moves = {}

Moves.Order = { "Move1", "Move2", "Move3", "Move4" }

Moves.Move1 = {
	Name = "Crimson Slash",
	Key = Enum.KeyCode.One,
	Cooldown = 8,
	Damage = 20,
	Windup = 0.32,
	Range = 18,
	HitboxSize = Vector3.new(9, 7, 12),
	HitboxOffset = CFrame.new(0, 0, -6),
	Knockback = 65,
	Stun = 1.2,
	Color = GameConfig.Colors.Primary,
	Description = "Blink forward with a devastating cleave.",
}

Moves.Move2 = {
	Name = "Meteor Fist",
	Key = Enum.KeyCode.Two,
	Cooldown = 14,
	Windup = 0.62,
	Radius = 15,
	Damage = 26,
	Knockback = 85,
	UpKnockback = 70,
	Stun = 1.5,
	Color = GameConfig.Colors.Ultimate,
	Description = "Leap into the sky and crater the earth.",
}

Moves.Move3 = {
	Name = "Void Barrage",
	Key = Enum.KeyCode.Three,
	Cooldown = 18,
	Ticks = 8,
	TickDamage = 4,
	FinalDamage = 10,
	TargetRange = 45,
	TickInterval = 0.14,
	TeleportRadius = 7,
	FinalKnockback = 90,
	Color = GameConfig.Colors.Secondary,
	Description = "Shatter space and strike from every angle.",
}

Moves.Move4 = {
	Name = "Heaven Piercer",
	Key = Enum.KeyCode.Four,
	Cooldown = 20,
	Damage = 32,
	Windup = 0.5,
	BeamLength = 130,
	ImpactRadius = 11,
	Knockback = 55,
	Color = GameConfig.Colors.Beam,
	Description = "Fire a piercing beam of concentrated aura.",
}

function Moves.GetByKey(keyCode)
	for _, id in ipairs(Moves.Order) do
		if Moves[id].Key == keyCode then
			return id, Moves[id]
		end
	end
	return nil
end

return Moves
