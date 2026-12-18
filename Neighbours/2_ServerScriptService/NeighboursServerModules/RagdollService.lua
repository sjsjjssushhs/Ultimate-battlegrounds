--!strict
-- NEIGHBOURS // RagdollService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Server-side ragdoll knockdowns: swaps Motor6Ds for BallSocketConstraints so every client
-- sees the same physical ragdoll, then restores the rig for a get-up.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Util = require(Shared:WaitForChild("Util"))

local RagdollService = {}

local ragdolled: {[Model]: boolean} = {}
local activeCounts: {[Model]: number} = {}

local R15_JOINTS = {
	{ Motor = "RightShoulder", Attachment0 = "RightShoulderRigAttachment", Attachment1 = "RightUpperArmRigAttachment" },
	{ Motor = "LeftShoulder", Attachment0 = "LeftShoulderRigAttachment", Attachment1 = "LeftUpperArmRigAttachment" },
	{ Motor = "RightHip", Attachment0 = "RightHipRigAttachment", Attachment1 = "RightUpperLegRigAttachment" },
	{ Motor = "LeftHip", Attachment0 = "LeftHipRigAttachment", Attachment1 = "LeftUpperLegRigAttachment" },
	{ Motor = "Neck", Attachment0 = "NeckRigAttachment", Attachment1 = "HeadRigAttachment" },
	{ Motor = "Waist", Attachment0 = "WaistRigAttachment", Attachment1 = "UpperTorsoRigAttachment" },
	{ Motor = "RightElbow", Attachment0 = "RightElbowRigAttachment", Attachment1 = "RightLowerArmRigAttachment" },
	{ Motor = "LeftElbow", Attachment0 = "LeftElbowRigAttachment", Attachment1 = "LeftLowerArmRigAttachment" },
	{ Motor = "RightKnee", Attachment0 = "RightKneeRigAttachment", Attachment1 = "RightLowerLegRigAttachment" },
	{ Motor = "LeftKnee", Attachment0 = "LeftKneeRigAttachment", Attachment1 = "LeftLowerLegRigAttachment" },
}

local function setupBallSockets(character: Model): {Constraint}
	local constraints: {Constraint} = {}
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return constraints
	end

	-- NoCollisionConstraints between limbs and torso so the ragdoll doesn't explode
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") then
			for _, other in ipairs(character:GetChildren()) do
				if other:IsA("BasePart") and other ~= part then
					local nocollide = Instance.new("NoCollisionConstraint")
					nocollide.Part0 = part
					nocollide.Part1 = other
					nocollide.Parent = character
					table.insert(constraints, nocollide)
				end
			end
		end
	end

	local isR15 = humanoid.RigType == Enum.HumanoidRigType.R15
	if isR15 then
		for _, joint in ipairs(R15_JOINTS) do
			local motor = character:FindFirstChild(joint.Motor, true)
			-- rig attachments live on the limbs/torso, not on the Motor6D
			local a0 = character:FindFirstChild(joint.Attachment0, true)
			local a1 = character:FindFirstChild(joint.Attachment1, true)
			if motor and motor:IsA("Motor6D") and a0 and a1 and a0:IsA("Attachment") and a1:IsA("Attachment") then
				local socket = Instance.new("BallSocketConstraint")
				socket.Attachment0 = a0
				socket.Attachment1 = a1
				socket.LimitsEnabled = true
				socket.TwistLimitsEnabled = true
				socket.Parent = motor.Parent
				motor.Enabled = false
				socket.Name = "NeighboursRagdollSocket"
				table.insert(constraints, socket)
			end
		end
	else
		for _, motor in ipairs(character:GetDescendants()) do
			if motor:IsA("Motor6D") then
				local a0 = Instance.new("Attachment")
				local a1 = Instance.new("Attachment")
				a0.CFrame = motor.C0
				a1.CFrame = motor.C1
				a0.Parent = motor.Part0
				a1.Parent = motor.Part1
				local socket = Instance.new("BallSocketConstraint")
				socket.Attachment0 = a0
				socket.Attachment1 = a1
				socket.LimitsEnabled = true
				socket.TwistLimitsEnabled = true
				socket.Parent = character
				socket.Name = "NeighboursRagdollSocket"
				motor.Enabled = false
				table.insert(constraints, socket)
				table.insert(constraints, a0)
				table.insert(constraints, a1)
			end
		end
	end
	return constraints
end

function RagdollService.isRagdolled(character: Model): boolean
	return ragdolled[character] == true
end

-- Ragdoll for `duration` seconds, then get up. Refreshes if already down.
function RagdollService.knockdown(character: Model, duration: number)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	activeCounts[character] = (activeCounts[character] or 0) + 1
	ragdolled[character] = true
	character:SetAttribute("Ragdolled", true)

	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
	humanoid.AutoRotate = false

	local constraints = setupBallSockets(character)

	task.delay(duration, function()
		activeCounts[character] = (activeCounts[character] or 1) - 1
		if (activeCounts[character] or 0) > 0 then
			return -- still being knocked down by a newer hit
		end
		activeCounts[character] = nil
		ragdolled[character] = nil

		if not character.Parent or humanoid.Health <= 0 then
			return
		end

		for _, constraint in ipairs(constraints) do
			constraint:Destroy()
		end

		for _, motor in ipairs(character:GetDescendants()) do
			if motor:IsA("Motor6D") then
				motor.Enabled = true
			end
		end

		humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		humanoid.AutoRotate = true
		character:SetAttribute("Ragdolled", false)
		character:SetAttribute("GetUpProtect", true)
		task.delay(1.0, function()
			character:SetAttribute("GetUpProtect", false)
		end)
	end)
end

function RagdollService.start()
	Players.PlayerRemoving:Connect(function(player)
		if player.Character then
			ragdolled[player.Character] = nil
			activeCounts[player.Character] = nil
		end
	end)
end

return RagdollService
