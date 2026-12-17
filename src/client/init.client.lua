--[[
	init.client.lua
	Client bootstrap: wires all controllers together with a dependency table.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("UBShared")
require(shared.Remotes).Get("VFX") -- ensure remotes exist before controllers bind

local deps = {}

deps.Camera = require(script.CameraController)
deps.VFX = require(script.VFXController)
deps.UI = require(script.UIController)
deps.State = require(script.StateController)
deps.Ragdoll = require(script.RagdollController)
deps.Animation = require(script.AnimationController)
deps.Combat = require(script.CombatController)

deps.Camera.Init()
deps.UI.Init()
deps.VFX.Init(deps)
deps.Animation.Init()
deps.State.Init(deps)
deps.Ragdoll.Init()
deps.Combat.Init(deps)

print("[UltimateBattlegrounds] Client systems online")
