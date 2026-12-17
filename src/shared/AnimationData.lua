--[[
	AnimationData.lua
	Animation registry. If you upload real Roblox animations, paste their IDs
	here and they take priority automatically. Id = 0 means the procedural
	Motor6D animator (ProceduralAnim) plays a hand-authored pose instead --
	so the game looks alive out of the box with zero asset uploads.
]]

local AnimationData = {
	M1_1 = { Id = 0, Priority = Enum.AnimationPriority.Action, Loop = false },
	M1_2 = { Id = 0, Priority = Enum.AnimationPriority.Action, Loop = false },
	M1_3 = { Id = 0, Priority = Enum.AnimationPriority.Action, Loop = false },
	M1_4 = { Id = 0, Priority = Enum.AnimationPriority.Action2, Loop = false },
	M1_Launcher = { Id = 0, Priority = Enum.AnimationPriority.Action2, Loop = false },
	M1_Slam = { Id = 0, Priority = Enum.AnimationPriority.Action2, Loop = false },
	M2 = { Id = 0, Priority = Enum.AnimationPriority.Action2, Loop = false },
	Block = { Id = 0, Priority = Enum.AnimationPriority.Movement, Loop = true },
	Dash = { Id = 0, Priority = Enum.AnimationPriority.Action, Loop = false },
	Move1 = { Id = 0, Priority = Enum.AnimationPriority.Action2, Loop = false },
	Move2_Jump = { Id = 0, Priority = Enum.AnimationPriority.Action2, Loop = false },
	Move2_Slam = { Id = 0, Priority = Enum.AnimationPriority.Action3, Loop = false },
	Move3 = { Id = 0, Priority = Enum.AnimationPriority.Action2, Loop = false },
	Move4_Charge = { Id = 0, Priority = Enum.AnimationPriority.Action2, Loop = false },
	Move4_Fire = { Id = 0, Priority = Enum.AnimationPriority.Action3, Loop = false },
	Ultimate_Charge = { Id = 0, Priority = Enum.AnimationPriority.Action4, Loop = false },
	Ultimate_Blast = { Id = 0, Priority = Enum.AnimationPriority.Action4, Loop = false },
}

return AnimationData
