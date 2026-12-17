--[[
	ProceduralAnim.lua
	A full procedural animation layer: hand-authored keyframe poses applied to
	Motor6D.Transform every Heartbeat with eased interpolation. Works on both
	R6 and R15 rigs, requires zero uploaded animation assets, and blends out
	automatically. This is what plays when AnimationData entries have Id = 0.
]]

local RunService = game:GetService("RunService")

local ProceduralAnim = {}

local rad = math.rad
local function a(x, y, z)
	return CFrame.Angles(rad(x), rad(y), rad(z))
end

local JOINT_ALIASES = {
	RightShoulder = { "RightShoulder", "Right Shoulder" },
	RightElbow = { "RightElbow", "Right Elbow" },
	LeftShoulder = { "LeftShoulder", "Left Shoulder" },
	LeftElbow = { "LeftElbow", "Left Elbow" },
	RightHip = { "RightHip", "Right Hip" },
	LeftHip = { "LeftHip", "Left Hip" },
	Waist = { "Waist", "RootJoint" },
	Neck = { "Neck" },
}

local EASING = {
	Linear = function(t) return t end,
	QuadOut = function(t) return 1 - (1 - t) * (1 - t) end,
	QuadIn = function(t) return t * t end,
	QuartOut = function(t) return 1 - (1 - t) ^ 4 end,
	BackOut = function(t)
		local c = 1.7
		return 1 + (c + 1) * (t - 1) ^ 3 + c * (t - 1) ^ 2
	end,
}

local POSES = {
	M1_1 = {
		ReturnTime = 0.22,
		Keyframes = {
			{ T = 0.07, Ease = "QuadIn", Joints = { RightShoulder = a(30, 0, -50), RightElbow = a(-70, 0, 0), Waist = a(0, -20, 0) } },
			{ T = 0.15, Ease = "QuartOut", Joints = { RightShoulder = a(-95, 0, 5), RightElbow = a(-8, 0, 0), Waist = a(0, 22, 0) } },
		},
	},
	M1_2 = {
		ReturnTime = 0.22,
		Keyframes = {
			{ T = 0.07, Ease = "QuadIn", Joints = { LeftShoulder = a(30, 0, 50), LeftElbow = a(-70, 0, 0), Waist = a(0, 20, 0) } },
			{ T = 0.15, Ease = "QuartOut", Joints = { LeftShoulder = a(-95, 0, -5), LeftElbow = a(-8, 0, 0), Waist = a(0, -22, 0) } },
		},
	},
	M1_3 = {
		ReturnTime = 0.22,
		Keyframes = {
			{ T = 0.09, Ease = "QuadIn", Joints = { RightShoulder = a(0, 0, -110), RightElbow = a(-90, 0, 0), Waist = a(0, -30, 0) } },
			{ T = 0.16, Ease = "QuartOut", Joints = { RightShoulder = a(-80, 0, -35), RightElbow = a(-10, 0, 0), Waist = a(0, 30, 0) } },
		},
	},
	M1_4 = {
		ReturnTime = 0.35,
		Keyframes = {
			{ T = 0.18, Ease = "QuadIn", Joints = { RightShoulder = a(120, 0, -60), RightElbow = a(-100, 0, 0), Waist = a(10, -35, 0) } },
			{ T = 0.30, Ease = "QuartOut", Joints = { RightShoulder = a(-120, 0, 10), RightElbow = a(0, 0, 0), Waist = a(-8, 30, 0), LeftShoulder = a(40, 0, 25) } },
		},
	},
	M1_Launcher = {
		ReturnTime = 0.35,
		Keyframes = {
			{ T = 0.14, Ease = "QuadIn", Joints = { RightShoulder = a(-140, 0, -20), RightElbow = a(-30, 0, 0), Waist = a(15, 0, 0) } },
			{ T = 0.26, Ease = "QuartOut", Joints = { RightShoulder = a(-170, 0, -10), RightElbow = a(0, 0, 0), Waist = a(-20, 0, 0) } },
		},
	},
	M1_Slam = {
		ReturnTime = 0.3,
		Keyframes = {
			{ T = 0.12, Ease = "QuadIn", Joints = { RightShoulder = a(-170, 0, -10), RightElbow = a(-10, 0, 0), Waist = a(-15, 0, 0) } },
			{ T = 0.22, Ease = "QuartOut", Joints = { RightShoulder = a(60, 0, 0), RightElbow = a(-20, 0, 0), Waist = a(20, 0, 0) } },
		},
	},
	M2 = {
		ReturnTime = 0.35,
		Keyframes = {
			{ T = 0.2, Ease = "QuadIn", Joints = { RightShoulder = a(140, 0, -40), RightElbow = a(-110, 0, 0), Waist = a(8, -25, 0) } },
			{ T = 0.32, Ease = "QuartOut", Joints = { RightShoulder = a(-100, 0, 0), RightElbow = a(-5, 0, 0), Waist = a(-5, 25, 0) } },
		},
	},
	Block = {
		ReturnTime = 0.2,
		Keyframes = {
			{ T = 0.12, Ease = "QuadOut", Joints = { RightShoulder = a(-70, 0, 55), RightElbow = a(-100, 0, 0), LeftShoulder = a(-70, 0, -55), LeftElbow = a(-100, 0, 0) } },
		},
	},
	Dash = {
		ReturnTime = 0.25,
		Keyframes = {
			{ T = 0.1, Ease = "QuartOut", Joints = { Waist = a(18, 0, 0), RightShoulder = a(50, 0, -15), LeftShoulder = a(50, 0, 15) } },
		},
	},
	Move1 = {
		ReturnTime = 0.4,
		Keyframes = {
			{ T = 0.16, Ease = "QuadIn", Joints = { RightShoulder = a(0, 0, -150), RightElbow = a(-60, 0, 0), Waist = a(0, -55, 0) } },
			{ T = 0.30, Ease = "QuartOut", Joints = { RightShoulder = a(-100, 0, -20), RightElbow = a(-5, 0, 0), Waist = a(0, 55, 0) } },
		},
	},
	Move2_Jump = {
		ReturnTime = 0.3,
		Keyframes = {
			{ T = 0.25, Ease = "QuadOut", Joints = { RightShoulder = a(-160, 0, -15), LeftShoulder = a(-160, 0, 15), RightElbow = a(-20, 0, 0), LeftElbow = a(-20, 0, 0), Waist = a(-10, 0, 0) } },
		},
	},
	Move2_Slam = {
		ReturnTime = 0.4,
		Keyframes = {
			{ T = 0.14, Ease = "QuadIn", Joints = { RightShoulder = a(80, 0, 0), LeftShoulder = a(80, 0, 0), Waist = a(25, 0, 0) } },
			{ T = 0.26, Ease = "QuartOut", Joints = { RightShoulder = a(-140, 0, 0), LeftShoulder = a(-140, 0, 0), Waist = a(-15, 0, 0) } },
		},
	},
	Move3 = {
		ReturnTime = 0.1,
		Keyframes = {
			{ T = 0.08, Ease = "QuartOut", Joints = { RightShoulder = a(-100, 0, 10), RightElbow = a(-10, 0, 0), Waist = a(0, 30, 0) } },
			{ T = 0.16, Ease = "QuartOut", Joints = { LeftShoulder = a(-100, 0, -10), LeftElbow = a(-10, 0, 0), Waist = a(0, -30, 0) } },
		},
	},
	Move4_Charge = {
		ReturnTime = 0.3,
		Keyframes = {
			{ T = 0.4, Ease = "QuadOut", Joints = { RightShoulder = a(-60, 0, -30), LeftShoulder = a(-60, 0, 30), RightElbow = a(-110, 0, 0), LeftElbow = a(-110, 0, 0), Waist = a(6, 0, 0) } },
		},
	},
	Move4_Fire = {
		ReturnTime = 0.35,
		Keyframes = {
			{ T = 0.1, Ease = "QuartOut", Joints = { RightShoulder = a(-95, 0, -8), LeftShoulder = a(-95, 0, 8), RightElbow = a(-5, 0, 0), LeftElbow = a(-5, 0, 0), Waist = a(-6, 0, 0) } },
		},
	},
	Ultimate_Charge = {
		ReturnTime = 0.4,
		Keyframes = {
			{ T = 0.7, Ease = "BackOut", Joints = { RightShoulder = a(-150, 0, -35), LeftShoulder = a(-150, 0, 35), RightElbow = a(-30, 0, 0), LeftElbow = a(-30, 0, 0), Waist = a(-12, 0, 0), Neck = a(-15, 0, 0) } },
		},
	},
	Ultimate_Blast = {
		ReturnTime = 0.6,
		Keyframes = {
			{ T = 0.18, Ease = "QuartOut", Joints = { RightShoulder = a(-70, 0, -70), LeftShoulder = a(-70, 0, 70), RightElbow = a(-10, 0, 0), LeftElbow = a(-10, 0, 0), Waist = a(15, 0, 0) } },
		},
	},
}

local activeSequences = {}
local jointCache = {}

local function resolveJoints(character)
	local cached = jointCache[character]
	if cached then
		return cached
	end
	local map = {}
	for _, motor in ipairs(character:GetDescendants()) do
		if motor:IsA("Motor6D") then
			for canonical, aliases in pairs(JOINT_ALIASES) do
				if table.find(aliases, motor.Name) and not map[canonical] then
					map[canonical] = motor
				end
			end
		end
	end
	jointCache[character] = map
	return map
end

local function clearJoints(character)
	jointCache[character] = nil
end

local function samplePose(sequence, t)
	local keyframes = sequence.Keyframes
	local identity = CFrame.identity
	local pose = {}

	if t <= keyframes[1].T then
		local alpha = math.clamp(t / math.max(keyframes[1].T, 0.001), 0, 1)
		alpha = (EASING[keyframes[1].Ease] or EASING.Linear)(alpha)
		for joint, target in pairs(keyframes[1].Joints) do
			pose[joint] = identity:Lerp(target, alpha)
		end
		return pose
	end

	local prev = keyframes[1]
	for i = 2, #keyframes do
		local current = keyframes[i]
		if t <= current.T then
			local span = math.max(current.T - prev.T, 0.001)
			local alpha = (t - prev.T) / span
			alpha = (EASING[current.Ease] or EASING.Linear)(alpha)
			for joint, target in pairs(current.Joints) do
				pose[joint] = (prev.Joints[joint] or identity):Lerp(target, alpha)
			end
			return pose
		end
		prev = current
	end

	local totalT = prev.T + sequence.ReturnTime
	if t >= totalT then
		return nil
	end
	local alpha = math.clamp((t - prev.T) / sequence.ReturnTime, 0, 1)
	alpha = (EASING.QuadOut or EASING.Linear)(alpha)
	for joint, from in pairs(prev.Joints) do
		pose[joint] = from:Lerp(identity, alpha)
	end
	return pose
end

RunService.Heartbeat:Connect(function()
	for character, list in pairs(activeSequences) do
		if not character.Parent then
			activeSequences[character] = nil
			continue
		end
		local joints = resolveJoints(character)
		for _, entry in ipairs(list) do
			local t = (os.clock() - entry.StartTime) * entry.Speed
			local pose = samplePose(entry.Sequence, t)
			if pose then
				for jointName, cf in pairs(pose) do
					local motor = joints[jointName]
					if motor then
						motor.Transform = cf
					end
				end
			else
				entry.Done = true
			end
		end
		local alive = {}
		for _, entry in ipairs(list) do
			if not entry.Done then
				table.insert(alive, entry)
			end
		end
		if #alive == 0 then
			activeSequences[character] = nil
		else
			activeSequences[character] = alive
		end
	end
end)

function ProceduralAnim.Play(character, poseName, speed)
	local sequence = POSES[poseName]
	if not sequence then
		return false
	end
	local list = activeSequences[character]
	if not list then
		list = {}
		activeSequences[character] = list
	end
	for _, entry in ipairs(list) do
		if entry.Name == poseName then
			entry.StartTime = os.clock()
			entry.Done = false
			return true
		end
	end
	table.insert(list, {
		Name = poseName,
		Sequence = sequence,
		StartTime = os.clock(),
		Speed = speed or 1,
		Done = false,
	})
	return true
end

function ProceduralAnim.Stop(character, poseName)
	local list = activeSequences[character]
	if not list then
		return
	end
	for i = #list, 1, -1 do
		if not poseName or list[i].Name == poseName then
			table.remove(list, i)
		end
	end
end

function ProceduralAnim.HasPose(poseName)
	return POSES[poseName] ~= nil
end

local function onCharacter(character)
	clearJoints(character)
	character.AncestryChanged:Connect(function(_, parent)
		if not parent then
			clearJoints(character)
			activeSequences[character] = nil
		end
	end)
end

if workspace then
	for _, model in ipairs(workspace:GetChildren()) do
		if model:IsA("Model") and model:FindFirstChildOfClass("Humanoid") then
			onCharacter(model)
		end
	end
	workspace.ChildAdded:Connect(function(child)
		if child:IsA("Model") and child:FindFirstChildOfClass("Humanoid") then
			onCharacter(child)
		end
	end)
end

return ProceduralAnim
