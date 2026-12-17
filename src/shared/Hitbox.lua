--[[
	Hitbox.lua
	Spatial-query hitbox engine built on GetPartBoundsInBox / GetPartBoundsInRadius.
	Polls over a duration, deduplicates characters, fires a Signal per hit.
	Used by the server for authoritative damage.
]]

local Signal = require(script.Parent.Signal)

local Hitbox = {}
Hitbox.__index = Hitbox

function Hitbox.new(config)
	local self = setmetatable({}, Hitbox)
	self.Character = assert(config.Character, "Hitbox requires a character")
	self.Size = config.Size or Vector3.new(6, 6, 6)
	self.Offset = config.Offset or CFrame.new(0, 0, -4)
	self.Duration = config.Duration or 0.15
	self.Interval = config.Interval or 1 / 30
	self.HitOnce = config.HitOnce ~= false
	self.MaxHits = config.MaxHits or 12
	self.HitPlayersOnly = config.HitPlayersOnly ~= false
	self.ExtraFilter = config.ExtraFilter or {}
	self.OnHit = Signal.new()
	self._hit = {}
	self._running = false
	return self
end

function Hitbox:GetRoot()
	local char = self.Character
	if not char or not char.Parent then
		return nil
	end
	return char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
end

local function resolveCharacter(part)
	return part and part:FindFirstAncestorOfClass("Model")
end

function Hitbox:Query()
	local root = self:GetRoot()
	if not root then
		return
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { self.Character, unpack(self.ExtraFilter) }
	params.MaxParts = 40

	local worldCFrame = root.CFrame * self.Offset
	local parts = workspace:GetPartBoundsInBox(worldCFrame, self.Size, params)

	local hitCount = 0
	for _, part in ipairs(parts) do
		if hitCount >= self.MaxHits then
			break
		end
		local model = resolveCharacter(part)
		if model and model ~= self.Character then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local rootPart = model:FindFirstChild("HumanoidRootPart")
			if humanoid and humanoid.Health > 0 and rootPart then
				local alreadyHit = self._hit[model]
				if not (self.HitOnce and alreadyHit) then
					self._hit[model] = true
					hitCount += 1
					self.OnHit:Fire(model, humanoid, rootPart, worldCFrame)
				end
			end
		end
	end
end

function Hitbox:Start()
	if self._running then
		return self
	end
	self._running = true
	task.spawn(function()
		local elapsed = 0
		while self._running and elapsed < self.Duration do
			self:Query()
			local step = task.wait(self.Interval)
			elapsed += step
		end
		self:Stop()
	end)
	return self
end

function Hitbox:Stop()
	self._running = false
end

function Hitbox:Destroy()
	self:Stop()
	self.OnHit:DisconnectAll()
end

-- One-shot spherical query centered on a world position.
function Hitbox.SphereQuery(position, radius, blacklist, maxParts)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = blacklist or {}
	params.MaxParts = maxParts or 30
	return workspace:GetPartBoundsInRadius(position, radius, params)
end

return Hitbox
