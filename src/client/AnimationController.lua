--[[
	AnimationController.lua
	Plays animations for the LOCAL character. If an AnimationData entry has a
	real asset Id the Animator track is used (these replicate to everyone).
	Id = 0 falls back to the procedural Motor6D animator (local-only visuals).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("UBShared")
local AnimationData = require(shared.AnimationData)
local ProceduralAnim = require(shared.ProceduralAnim)

local AnimationController = {}

local player = Players.LocalPlayer
local tracks = {}
local character = nil
local suppressToken = 0

-- The default "Animate" script constantly plays Core-priority idle/walk tracks
-- that overwrite our procedural Motor6D poses. We suppress it while a
-- procedural attack pose is playing, then hand control back.
local function suppressDefaultAnimations(duration)
	local char = character
	if not char then
		return
	end
	local animate = char:FindFirstChild("Animate")
	if not animate then
		return
	end
	local animator = char:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			track:Stop(0.05)
		end
	end
	animate.Disabled = true
	suppressToken += 1
	local token = suppressToken
	task.delay(duration, function()
		if token == suppressToken and animate.Parent then
			animate.Disabled = false
		end
	end)
end

local PROCEDURAL_SUPPRESS_TIME = 0.85

local function loadTracks(char)
	tracks = {}
	local animator = char:FindFirstChildOfClass("Animator") or char:WaitForChild("Humanoid", 5) and char:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	for name, data in pairs(AnimationData) do
		if data.Id and data.Id > 0 then
			local animation = Instance.new("Animation")
			animation.AnimationId = "rbxassetid://" .. data.Id
			local ok, track = pcall(function()
				return animator:LoadAnimation(animation)
			end)
			if ok and track then
				track.Priority = data.Priority
				track.Looped = data.Loop
				tracks[name] = track
			end
		end
	end
end

function AnimationController.Init()
	player.CharacterAdded:Connect(function(char)
		character = char
		task.wait(0.5)
		loadTracks(char)
	end)
	if player.Character then
		character = player.Character
		task.spawn(loadTracks, player.Character)
	end
end

function AnimationController.Play(name, fadeTime, speed)
	local data = AnimationData[name]
	if not data then
		return
	end
	local track = tracks[name]
	if track then
		track:Play(fadeTime or 0.1, 1, speed or 1)
	elseif character then
		suppressDefaultAnimations(PROCEDURAL_SUPPRESS_TIME)
		ProceduralAnim.Play(character, name, speed or 1)
	end
end

function AnimationController.Stop(name, fadeTime)
	local track = tracks[name]
	if track then
		track:Stop(fadeTime or 0.15)
	elseif character then
		ProceduralAnim.Stop(character, name)
	end
end

function AnimationController.PlayOnModel(model, name, speed)
	ProceduralAnim.Play(model, name, speed or 1)
end

return AnimationController
