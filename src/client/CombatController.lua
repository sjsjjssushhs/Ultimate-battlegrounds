--[[
	CombatController.lua
	Player-facing combat brain: M1 combo (with launcher/downslam finishers),
	M2 block breaker, F block, Q dash with afterimages, the four ability
	keys with full local sequences, and the G-key ultimate.
	Local prediction plays immediately; the server validates and resolves.
]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local shared = ReplicatedStorage:WaitForChild("UBShared")
local GameConfig = require(shared.GameConfig)
local Moves = require(shared.Moves)
local Remotes = require(shared.Remotes)

local CombatController = {}

local player = Players.LocalPlayer
local combatRequest

local deps

local comboIndex = 0
local lastM1 = 0
local busyUntil = 0
local blocking = false
local dashReadyAt = 0
local ultimateLockUntil = 0
local moveCooldowns = {}
local barrageActive = false
local blockLoopToken = 0

--------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------

local function characterState()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (character and humanoid and root) or humanoid.Health <= 0 then
		return nil
	end
	return character, humanoid, root
end

local function isDisabled()
	local character = player.Character
	if not character then
		return true
	end
	return character:GetAttribute("Stunned") == true
		or character:GetAttribute("Ragdolled") == true
		or character:GetAttribute("Invulnerable") == true
end

local function send(payload)
	combatRequest:FireServer(payload)
end

local function busy(duration)
	busyUntil = math.max(busyUntil, os.clock() + duration)
end

local function isBusy()
	return os.clock() < busyUntil
end

local function onMoveCooldown(id)
	return os.clock() < (moveCooldowns[id] or 0)
end

--------------------------------------------------------------------
-- M1 combo
--------------------------------------------------------------------

local function doM1()
	if isBusy() or blocking or isDisabled() then
		return
	end
	local character, _, root = characterState()
	if not character then
		return
	end

	local now = os.clock()
	if now - lastM1 > GameConfig.Combat.M1ComboReset then
		comboIndex = 0
	end
	comboIndex = comboIndex + 1
	if comboIndex > 4 then
		comboIndex = 1
	end
	lastM1 = now

	local launch = comboIndex == 4 and UserInputService:IsKeyDown(Enum.KeyCode.Space)
	local slam = comboIndex == 4 and root.AssemblyLinearVelocity.Y < -6

	if comboIndex == 4 then
		busy(0.55)
		deps.Animation.Play(launch and "M1_Launcher" or (slam and "M1_Slam" or "M1_4"))
		deps.Camera.KickFOV(5)
		deps.Camera.Impulse(0.8)
	else
		busy(0.32)
		deps.Animation.Play("M1_" .. comboIndex)
	end

	deps.VFX.PlaySound("Punch", nil, 0.45)
	send({ Action = "M1", ComboIndex = comboIndex, Launch = launch == true, Slam = slam == true })
end

--------------------------------------------------------------------
-- M2 heavy
--------------------------------------------------------------------

local function doM2()
	if isBusy() or blocking or isDisabled() or onMoveCooldown("M2") then
		return
	end
	local character = characterState()
	if not character then
		return
	end
	busy(0.65)
	deps.Animation.Play("M2")
	deps.Camera.KickFOV(4)
	deps.VFX.PlaySound("Heavy", nil, 0.5)
	send({ Action = "M2" })
end

--------------------------------------------------------------------
-- Block
--------------------------------------------------------------------

local function setBlocking(enabled)
	local character, humanoid = characterState()
	if not character then
		return
	end
	if blocking == enabled then
		return
	end
	if enabled and (isBusy() or isDisabled()) then
		return
	end
	blocking = enabled
	send({ Action = "Block", Enabled = enabled })
	humanoid.WalkSpeed = enabled and GameConfig.Combat.BlockWalkSpeed or GameConfig.Combat.BaseWalkSpeed

	blockLoopToken += 1
	local token = blockLoopToken
	task.spawn(function()
		while blocking and token == blockLoopToken do
			deps.Animation.Play("Block")
			task.wait(0.25)
		end
		if token == blockLoopToken then
			deps.Animation.Stop("Block")
		end
	end)
end

--------------------------------------------------------------------
-- Dash
--------------------------------------------------------------------

local function doDash()
	if isDisabled() or os.clock() < dashReadyAt or blocking then
		return
	end
	local character, humanoid, root = characterState()
	if not character then
		return
	end
	dashReadyAt = os.clock() + GameConfig.Combat.DashCooldown

	local direction = humanoid.MoveDirection
	if direction.Magnitude < 0.1 then
		direction = root.CFrame.LookVector
	end
	direction = Vector3.new(direction.X, 0, direction.Z).Unit

	root.AssemblyLinearVelocity = direction * GameConfig.Combat.DashSpeed
	deps.Animation.Play("Dash")
	deps.VFX.PlaySound("Punch", nil, 0.3, 1.4)

	task.spawn(function()
		local steps = 5
		for i = 1, steps do
			deps.VFX.SpawnAfterimage(character)
			task.wait(GameConfig.Combat.DashDuration / steps)
		end
	end)
end

--------------------------------------------------------------------
-- Moves
--------------------------------------------------------------------

local function doMove1()
	if isBusy() or blocking or isDisabled() or onMoveCooldown("Move1") then
		return
	end
	local character, _, root = characterState()
	if not character then
		return
	end
	busy(0.7)
	deps.Animation.Play("Move1")
	deps.VFX.PlaySound("Heavy", nil, 0.6, 1.1)
	deps.Camera.KickFOV(6)

	local direction = root.CFrame.LookVector
	task.spawn(function()
		for i = 1, 6 do
			deps.VFX.SpawnAfterimage(character, Moves.Move1.Color)
			task.wait(0.045)
		end
	end)
	task.delay(0.08, function()
		if root.Parent then
			root.AssemblyLinearVelocity = direction * 75 + Vector3.new(0, 8, 0)
		end
	end)
	send({ Action = "Move1" })
end

local function doMove2()
	if isBusy() or blocking or isDisabled() or onMoveCooldown("Move2") then
		return
	end
	local character = characterState()
	if not character then
		return
	end
	busy(1.4)
	deps.Animation.Play("Move2_Jump")
	deps.VFX.PlaySound("Heavy", nil, 0.6, 0.9)
	send({ Action = "Move2" })
	task.delay(Moves.Move2.Windup, function()
		deps.Animation.Play("Move2_Slam")
		deps.Camera.Impulse(2)
	end)
end

local function doMove3()
	if isBusy() or blocking or isDisabled() or onMoveCooldown("Move3") or barrageActive then
		return
	end
	local character = characterState()
	if not character then
		return
	end
	busy(2)
	deps.Animation.Play("Move3")
	deps.VFX.PlaySound("UI", nil, 0.4, 0.8)
	send({ Action = "Move3" })
end

local function runBarrage(target, ticks, interval)
	if barrageActive then
		return
	end
	barrageActive = true
	if not characterState() then
		return
	end

	task.spawn(function()
		local rng = Random.new()
		for i = 1, ticks do
			local targetRoot = target and target:FindFirstChild("HumanoidRootPart")
			local myChar = player.Character
			local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
			if not (targetRoot and myRoot) then
				break
			end
			local angle = (i / ticks) * math.pi * 2 + rng:NextNumber() * 0.8
			local offset = CFrame.new(math.cos(angle) * Moves.Move3.TeleportRadius, rng:NextNumber() * 3, math.sin(angle) * Moves.Move3.TeleportRadius)
			myChar:PivotTo(CFrame.lookAt(targetRoot.Position + offset.Position, targetRoot.Position))
			deps.VFX.SpawnAfterimage(myChar, Moves.Move3.Color)
			deps.Animation.Play(i % 2 == 0 and "M1_2" or "M1_1", 0.05, 1.5)
			combatRequest:FireServer({ Action = "BarrageTick" })
			deps.Camera.Impulse(0.5)
			task.wait(interval + 0.04)
		end

		local targetRoot = target and target:FindFirstChild("HumanoidRootPart")
		local myChar = player.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if targetRoot and myRoot and targetRoot.Parent then
			local dir = (targetRoot.Position - myRoot.Position).Unit
			myChar:PivotTo(CFrame.lookAt(targetRoot.Position + dir * 5, targetRoot.Position))
			deps.Animation.Play("M1_4")
			deps.Camera.KickFOV(8)
			deps.Camera.Impulse(2.5)
			combatRequest:FireServer({ Action = "BarrageTick", Final = true })
		end
		barrageActive = false
	end)
end

local function doMove4()
	if isBusy() or blocking or isDisabled() or onMoveCooldown("Move4") then
		return
	end
	local character = characterState()
	if not character then
		return
	end
	busy(1.3)
	deps.Animation.Play("Move4_Charge")
	deps.VFX.PlaySound("UI", nil, 0.5, 0.7)
	deps.Camera.SetBlur(10, 0.35)

	task.delay(Moves.Move4.Windup, function()
		local cam = workspace.CurrentCamera
		deps.Animation.Play("Move4_Fire")
		deps.Camera.KickFOV(-8)
		deps.Camera.Impulse(1.5)
		deps.Camera.SetBlur(0, 0.4)
		send({ Action = "Move4", Direction = cam and cam.CFrame.LookVector or nil })
	end)
end

--------------------------------------------------------------------
-- Ultimate
--------------------------------------------------------------------

local function doUltimate()
	if isBusy() or isDisabled() or os.clock() < ultimateLockUntil then
		return
	end
	if deps.State.GetMeter() < GameConfig.Meter.Max then
		deps.UI.DenyUltimate()
		return
	end
	local character = characterState()
	if not character then
		return
	end
	ultimateLockUntil = os.clock() + GameConfig.Ultimate.ChargeTime + 8
	busy(GameConfig.Ultimate.ChargeTime + 1)
	deps.Animation.Play("Ultimate_Charge")
	deps.VFX.PlaySound("UI", nil, 0.8, 0.5)
	send({ Action = "Ultimate" })

	task.delay(GameConfig.Ultimate.ChargeTime, function()
		deps.Animation.Play("Ultimate_Blast")
	end)
end

--------------------------------------------------------------------
-- Input wiring
--------------------------------------------------------------------

local function bindAction(name, keyCode, title, callback)
	ContextActionService:BindAction(name, callback, true, keyCode)
	ContextActionService:SetTitle(name, title)
	local button = ContextActionService:GetButton(name)
	if button then
		button.Size = UDim2.fromOffset(64, 64)
	end
end

function CombatController.Init(controllerDeps)
	deps = controllerDeps
	combatRequest = Remotes.Get("CombatRequest")
	deps.State.SetBarrageRunner(runBarrage)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			doM1()
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			doM2()
		elseif input.KeyCode == Enum.KeyCode.F then
			setBlocking(true)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.F then
			setBlocking(false)
		end
	end)

	bindAction("UBDash", Enum.KeyCode.Q, "DASH", function(_, state)
		if state == Enum.UserInputState.Begin then
			doDash()
		end
	end)
	bindAction("UBMove1", Enum.KeyCode.One, "1", function(_, state)
		if state == Enum.UserInputState.Begin then
			doMove1()
		end
	end)
	bindAction("UBMove2", Enum.KeyCode.Two, "2", function(_, state)
		if state == Enum.UserInputState.Begin then
			doMove2()
		end
	end)
	bindAction("UBMove3", Enum.KeyCode.Three, "3", function(_, state)
		if state == Enum.UserInputState.Begin then
			doMove3()
		end
	end)
	bindAction("UBMove4", Enum.KeyCode.Four, "4", function(_, state)
		if state == Enum.UserInputState.Begin then
			doMove4()
		end
	end)
	bindAction("UBUltimate", GameConfig.Ultimate.Key, "ULT", function(_, state)
		if state == Enum.UserInputState.Begin then
			doUltimate()
		end
	end)

	player.CharacterAdded:Connect(function()
		comboIndex = 0
		busyUntil = 0
		blocking = false
		barrageActive = false
	end)
end

return CombatController
