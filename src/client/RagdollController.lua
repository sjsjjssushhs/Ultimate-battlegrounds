--[[
	RagdollController.lua
	Each client ragdolls its OWN character when the server flips the
	"Ragdolled" attribute (attributes replicate automatically). Builds
	BallSocketConstraints from existing Motor6Ds for a physical ragdoll.
]]

local Players = game:GetService("Players")

local RagdollController = {}

local player = Players.LocalPlayer

local ragdollRefs = {}

local function buildRagdoll(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid:GetState() == Enum.HumanoidStateType.Dead then
		return
	end

	local refs = { Constraints = {}, Motors = {} }

	for _, motor in ipairs(character:GetDescendants()) do
		if motor:IsA("Motor6D") and motor.Name ~= "RootJoint" and motor.Name ~= "Root" and motor.Part0 and motor.Part1 then
			local a0 = Instance.new("Attachment")
			a0.Name = "UBRagdollAttachment0"
			a0.CFrame = motor.C0
			a0.Parent = motor.Part0

			local a1 = Instance.new("Attachment")
			a1.Name = "UBRagdollAttachment1"
			a1.CFrame = motor.C1
			a1.Parent = motor.Part1

			local socket = Instance.new("BallSocketConstraint")
			socket.Name = "UBRagdollSocket"
			socket.Attachment0 = a0
			socket.Attachment1 = a1
			socket.LimitsEnabled = true
			socket.TwistLimitsEnabled = true
			socket.TwistLowerAngle = -45
			socket.TwistUpperAngle = 45
			socket.UpperAngle = 60
			socket.Parent = motor.Part0

			motor.Enabled = false

			table.insert(refs.Constraints, socket)
			table.insert(refs.Constraints, a0)
			table.insert(refs.Constraints, a1)
			table.insert(refs.Motors, motor)
		end
	end

	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	humanoid.AutoRotate = false
	ragdollRefs[character] = refs
end

local function clearRagdoll(character)
	local refs = ragdollRefs[character]
	if not refs then
		return
	end
	ragdollRefs[character] = nil
	for _, constraint in ipairs(refs.Constraints) do
		if constraint then
			constraint:Destroy()
		end
	end
	for _, motor in ipairs(refs.Motors) do
		if motor and motor.Parent then
			motor.Enabled = true
		end
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid.AutoRotate = true
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end

local function watchCharacter(character)
	local function apply()
		if character:GetAttribute("Ragdolled") then
			buildRagdoll(character)
		else
			clearRagdoll(character)
		end
	end
	character:GetAttributeChangedSignal("Ragdolled"):Connect(apply)
	if character:GetAttribute("Ragdolled") then
		task.wait(0.1)
		apply()
	end
end

function RagdollController.Init()
	player.CharacterAdded:Connect(function(character)
		task.wait(0.3)
		watchCharacter(character)
	end)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

return RagdollController
