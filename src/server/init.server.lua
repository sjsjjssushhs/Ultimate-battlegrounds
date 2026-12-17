--[[
	init.server.lua
	Server bootstrap: initializes remotes and wires up the combat + ultimate services.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("UBShared")

require(shared.Remotes).InitServer()

local CombatService = require(script.CombatService)
local UltimateService = require(script.UltimateService)

UltimateService.Init(CombatService)
CombatService.Init()

print("[UltimateBattlegrounds] Server systems online")
