local CombatPhysics = {}

function CombatPhysics.applyVelocity(rootPart, velocity, duration)
	if not rootPart or not rootPart.Parent then
		return
	end
	local existing = rootPart:FindFirstChild("CombatLinearVelocity")
	if existing then
		existing:Destroy()
	end
	local linearVelocity = Instance.new("LinearVelocity")
	linearVelocity.Name = "CombatLinearVelocity"
	linearVelocity.ApplyAtCenterOfMass = true
	linearVelocity.MaxForce = 1000000
	linearVelocity.VectorVelocity = velocity
	linearVelocity.Parent = rootPart
	task.delay(duration or 0.25, function()
		if linearVelocity.Parent == rootPart then
			linearVelocity:Destroy()
		end
	end)
end

function CombatPhysics.knockback(rootPart, direction, force, upward)
	local velocity = direction * force + Vector3.new(0, upward or 0, 0)
	CombatPhysics.applyVelocity(rootPart, velocity, 0.38)
end

return CombatPhysics
