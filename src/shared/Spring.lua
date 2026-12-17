--[[
	Spring.lua
	Physically-based damped spring for buttery-smooth UI and camera motion.
	Works on numbers; wrap multiple springs for vectors.
]]

local Spring = {}
Spring.__index = Spring

function Spring.new(frequency, dampingRatio, initialPosition)
	assert(frequency > 0, "Spring frequency must be > 0")
	local self = setmetatable({}, Spring)
	self.Frequency = frequency
	self.Damping = dampingRatio or 1
	self.Position = initialPosition or 0
	self.Target = self.Position
	self.Velocity = 0
	return self
end

function Spring:SetTarget(target)
	self.Target = target
	return self
end

function Spring:Impulse(velocity)
	self.Velocity = self.Velocity + velocity
	return self
end

function Spring:Snap(target)
	self.Target = target
	self.Position = target
	self.Velocity = 0
	return self
end

-- Semi-implicit Euler with substepping for stability at low framerate.
function Spring:Update(dt)
	local steps = math.max(1, math.ceil(dt / (1 / 120)))
	local h = dt / steps
	local f = self.Frequency * math.pi * 2
	for _ = 1, steps do
		local x = self.Position - self.Target
		local a = -f * f * x - 2 * self.Damping * f * self.Velocity
		self.Velocity = self.Velocity + a * h
		self.Position = self.Position + self.Velocity * h
	end
	return self.Position
end

return Spring
