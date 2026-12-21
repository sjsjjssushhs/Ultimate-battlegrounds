local RunService = game:GetService("RunService")

local ProceduralAnimator = {}

local jointDefinitions = {
	LeftShoulder = {
		parts = { "Left Arm", "Left Upper Arm" },
		motors = { "LeftShoulder" },
	},
	RightShoulder = {
		parts = { "Right Arm", "Right Upper Arm" },
		motors = { "RightShoulder" },
	},
	LeftHip = {
		parts = { "Left Leg", "Left Upper Leg" },
		motors = { "LeftHips", "LeftHip" },
	},
	RightHip = {
		parts = { "Right Leg", "Right Upper Leg" },
		motors = { "RightHips", "RightHip" },
	},
	Waist = {
		parts = { "Torso" },
		motors = { "Waist" },
	},
	Neck = {
		parts = { "Head" },
		motors = { "Neck" },
	},
}

local function clamp(value, minimum, maximum)
	return math.max(minimum, math.min(maximum, value))
end

local function findJoint(character, definition)
	for _, partName in ipairs(definition.parts) do
		local part = character:FindFirstChild(partName)
		if part then
			for _, motorName in ipairs(definition.motors) do
				local motor = part:FindFirstChild(motorName)
				if motor then
					return motor
				end
			end
		end
	end
	return nil
end

local function pulse(value)
	value = clamp(value, 0, 1)
	return math.sin(math.pi * value)
end

local function attackCurve(value)
	value = clamp(value, 0, 1)
	if value < 0.22 then
		return 0
	elseif value < 0.42 then
		return (value - 0.22) / 0.2
	end
	return math.max(0, 1 - (value - 0.42) / 0.58)
end

local function blendPose(first, second, alpha)
	local result = {}
	local keys = {}
	for key in pairs(first) do
		keys[key] = true
	end
	for key in pairs(second) do
		keys[key] = true
	end
	for key in pairs(keys) do
		local firstValue = first[key] or Vector3.zero
		local secondValue = second[key] or Vector3.zero
		result[key] = firstValue:Lerp(secondValue, alpha)
	end
	return result
end

local function idlePose(time)
	local breath = math.sin(time * 2.2)
	return {
		LeftShoulder = Vector3.new(-24 + breath * 2, -10, -6),
		RightShoulder = Vector3.new(-24 - breath * 2, 10, 6),
		LeftHip = Vector3.new(4, 0, 0),
		RightHip = Vector3.new(-4, 0, 0),
		Waist = Vector3.new(breath * 1.5, 0, 0),
		Neck = Vector3.new(-breath * 1.5, 0, 0),
	}
end

local function runPose(rootPart, time)
	local horizontalSpeed = Vector3.new(rootPart.Velocity.X, 0, rootPart.Velocity.Z).Magnitude
	local amount = clamp(horizontalSpeed / 16, 0, 1)
	local cycle = math.sin(time * 12) * amount
	return {
		LeftShoulder = Vector3.new(-cycle * 30 - 18, -10, -6),
		RightShoulder = Vector3.new(cycle * 30 - 18, 10, 6),
		LeftHip = Vector3.new(cycle * 38, 0, 0),
		RightHip = Vector3.new(-cycle * 38, 0, 0),
		Waist = Vector3.new(8 * amount, 0, cycle * 3),
		Neck = Vector3.new(-4 * amount, 0, 0),
	}
end

local function blockPose()
	return {
		LeftShoulder = Vector3.new(-78, -38, -24),
		RightShoulder = Vector3.new(-78, 38, 24),
		LeftHip = Vector3.new(12, 0, 0),
		RightHip = Vector3.new(-12, 0, 0),
		Waist = Vector3.new(10, 0, 0),
		Neck = Vector3.new(4, 0, 0),
	}
end

local function punchPose(punchNumber, value)
	local strike = attackCurve(value)
	if punchNumber == 1 then
		return {
			RightShoulder = Vector3.new(-98 * strike, -12 * strike, 0),
			LeftShoulder = Vector3.new(-42 - strike * 18, 24, 10),
			LeftHip = Vector3.new(12 * strike, 0, 0),
			RightHip = Vector3.new(-12 * strike, 0, 0),
			Waist = Vector3.new(0, -18 * strike, 0),
		}
	elseif punchNumber == 2 then
		return {
			LeftShoulder = Vector3.new(-98 * strike, 12 * strike, 0),
			RightShoulder = Vector3.new(-42 - strike * 18, -24, -10),
			LeftHip = Vector3.new(-12 * strike, 0, 0),
			RightHip = Vector3.new(12 * strike, 0, 0),
			Waist = Vector3.new(0, 18 * strike, 0),
		}
	elseif punchNumber == 3 then
		return {
			RightShoulder = Vector3.new(-68 * strike, -78 * strike, -24 * strike),
			LeftShoulder = Vector3.new(-45, 28, 12),
			LeftHip = Vector3.new(16 * strike, 0, 0),
			RightHip = Vector3.new(-16 * strike, 0, 0),
			Waist = Vector3.new(0, -38 * strike, 0),
			Neck = Vector3.new(0, -16 * strike, 0),
		}
	else
		return {
			LeftShoulder = Vector3.new(-82 * strike, 24 * strike, 12 * strike),
			RightShoulder = Vector3.new(-112 * strike, -18 * strike, -8 * strike),
			LeftHip = Vector3.new(20 * strike, 0, 0),
			RightHip = Vector3.new(-20 * strike, 0, 0),
			Waist = Vector3.new(18 * strike, -26 * strike, 0),
			Neck = Vector3.new(-8 * strike, 0, 0),
		}
	end
end

local function dashPose(directionName, value)
	local strength = pulse(value)
	local waistX = 8
	local waistY = 0
	if directionName == "Forward" then
		waistX = 28
	elseif directionName == "Backward" then
		waistX = -24
	elseif directionName == "Left" then
		waistY = 24
	elseif directionName == "Right" then
		waistY = -24
	end
	return {
		LeftShoulder = Vector3.new(38 * strength, -18, -12),
		RightShoulder = Vector3.new(38 * strength, 18, 12),
		LeftHip = Vector3.new(-28 * strength, 0, 0),
		RightHip = Vector3.new(28 * strength, 0, 0),
		Waist = Vector3.new(waistX * strength, waistY * strength, 0),
		Neck = Vector3.new(-waistX * 0.35 * strength, 0, 0),
	}
end

local function hitPose(value, knockback)
	local strength = pulse(value)
	local direction = knockback and -1 or 1
	return {
		LeftShoulder = Vector3.new(32 * strength, -38 * strength, -22 * strength),
		RightShoulder = Vector3.new(32 * strength, 38 * strength, 22 * strength),
		LeftHip = Vector3.new(-18 * strength, 0, 0),
		RightHip = Vector3.new(18 * strength, 0, 0),
		Waist = Vector3.new(-28 * strength * direction, 10 * strength, 8 * strength),
		Neck = Vector3.new(-18 * strength * direction, 0, 0),
	}
end

local function uppercutPose(value)
	local strike = attackCurve(value)
	return {
		RightShoulder = Vector3.new(-148 * strike, -12 * strike, 0),
		LeftShoulder = Vector3.new(-48, 28, 12),
		LeftHip = Vector3.new(16 * strike, 0, 0),
		RightHip = Vector3.new(-16 * strike, 0, 0),
		Waist = Vector3.new(-22 * strike, -12 * strike, 0),
		Neck = Vector3.new(12 * strike, 0, 0),
	}
end

local function downslamPose(value)
	local strike = attackCurve(value)
	return {
		LeftShoulder = Vector3.new(122 * strike, -20, -12),
		RightShoulder = Vector3.new(122 * strike, 20, 12),
		LeftHip = Vector3.new(-28 * strike, 0, 0),
		RightHip = Vector3.new(28 * strike, 0, 0),
		Waist = Vector3.new(36 * strike, 0, 0),
		Neck = Vector3.new(18 * strike, 0, 0),
	}
end

local function shockwavePose(value)
	local strength = pulse(value)
	return {
		LeftShoulder = Vector3.new(-32, -22, -88 * strength),
		RightShoulder = Vector3.new(-32, 22, 88 * strength),
		LeftHip = Vector3.new(12 * strength, 0, 0),
		RightHip = Vector3.new(-12 * strength, 0, 0),
		Waist = Vector3.new(-14 * strength, 0, 0),
		Neck = Vector3.new(8 * strength, 0, 0),
	}
end

local function finisherPose(value)
	local strike = attackCurve(value)
	return {
		LeftShoulder = Vector3.new(-124 * strike, -62 * strike, -32 * strike),
		RightShoulder = Vector3.new(-124 * strike, 62 * strike, 32 * strike),
		LeftHip = Vector3.new(24 * strike, 0, 0),
		RightHip = Vector3.new(-24 * strike, 0, 0),
		Waist = Vector3.new(28 * strike, 0, 0),
		Neck = Vector3.new(-12 * strike, 0, 0),
	}
end

function ProceduralAnimator.create(character)
	local humanoid = character:WaitForChild("Humanoid")
	local rootPart = character:WaitForChild("HumanoidRootPart")
	local joints = {}
	for jointName, definition in pairs(jointDefinitions) do
		local motor = findJoint(character, definition)
		if motor then
			joints[jointName] = { motor = motor }
		end
	end

	local defaultAnimator = humanoid:FindFirstChildOfClass("Animator")
	local animationConnection
	if defaultAnimator and next(joints) ~= nil then
		defaultAnimator:StopAllAnimations()
		animationConnection = defaultAnimator.AnimationPlayed:Connect(function()
			defaultAnimator:StopAllAnimations()
		end)
	end
	for _, joint in pairs(joints) do
		joint.c0 = joint.motor.C0
		joint.c1 = joint.motor.C1
	end

	local destroyed = false
	local currentName = "Idle"
	local currentStart = os.clock()
	local currentDuration = 0.2
	local currentSerial = 0
	local transitionStart = currentStart
	local lastPose = idlePose(currentStart)

	local function applyPose(pose)
		for jointName, joint in pairs(joints) do
			if joint.motor.Parent then
				local angles = pose[jointName] or Vector3.zero
				local offset = CFrame.Angles(math.rad(angles.X), math.rad(angles.Y), math.rad(angles.Z))
				joint.motor.C0 = joint.c0 * offset
			end
		end
	end

	local function getTargetPose(name, value, time)
		if name == "Block" then
			return blockPose()
		elseif name == "Punch1" then
			return punchPose(1, value)
		elseif name == "Punch2" then
			return punchPose(2, value)
		elseif name == "Punch3" then
			return punchPose(3, value)
		elseif name == "Punch4" then
			return punchPose(4, value)
		elseif name == "DashForward" then
			return dashPose("Forward", value)
		elseif name == "DashBackward" then
			return dashPose("Backward", value)
		elseif name == "DashLeft" then
			return dashPose("Left", value)
		elseif name == "DashRight" then
			return dashPose("Right", value)
		elseif name == "HitReact" then
			return hitPose(value, false)
		elseif name == "Knockback" then
			return hitPose(value, true)
		elseif name == "Uppercut" then
			return uppercutPose(value)
		elseif name == "Downslam" then
			return downslamPose(value)
		elseif name == "Shockwave" then
			return shockwavePose(value)
		elseif name == "Finisher" then
			return finisherPose(value)
		elseif name == "Idle" then
			local horizontalSpeed = Vector3.new(rootPart.Velocity.X, 0, rootPart.Velocity.Z).Magnitude
			if horizontalSpeed > 4 or humanoid.MoveDirection.Magnitude > 0.1 then
				return runPose(rootPart, time)
			end
			return idlePose(time)
		end
		return idlePose(time)
	end

	local function play(name, duration, serial)
		if destroyed then
			return
		end
		if serial and serial <= currentSerial then
			return
		end
		currentName = name or "Idle"
		currentStart = os.clock()
		currentDuration = math.max(0.05, duration or 0.3)
		if serial then
			currentSerial = serial
		else
			currentSerial += 1
		end
		transitionStart = currentStart
	end

	local function update()
		if destroyed then
			return
		end
		local time = os.clock()
		local value = (time - currentStart) / currentDuration
		if currentName ~= "Idle" and currentName ~= "Block" and value >= 1 then
			currentName = "Idle"
			currentStart = time
			transitionStart = time
			value = 0
		end
		if currentName == "Block" then
			value = 0
		end
		local targetPose = getTargetPose(currentName, clamp(value, 0, 1), time)
		local blend = clamp((time - transitionStart) / 0.08, 0, 1)
		local pose = blendPose(lastPose, targetPose, blend)
		applyPose(pose)
		lastPose = pose
	end

	local connection = RunService.RenderStepped:Connect(update)

	local function destroy()
		if destroyed then
			return
		end
		destroyed = true
		connection:Disconnect()
		if animationConnection then
			animationConnection:Disconnect()
		end
		for _, joint in pairs(joints) do
			if joint.motor.Parent then
				joint.motor.C0 = joint.c0
				joint.motor.C1 = joint.c1
			end
		end
	end

	return {
		Play = play,
		Destroy = destroy,
	}
end

return ProceduralAnimator
