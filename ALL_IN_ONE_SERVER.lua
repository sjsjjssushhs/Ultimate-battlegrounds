--[[
	ULTIMATE BATTLEGROUNDS - SERVER SCRIPT (paste as a Script into ServerScriptService)
	
	HOW TO INSTALL (2 scripts total):
	1. This file: right-click ServerScriptService in Explorer -> Insert Object -> Script.
	   Open it, delete the default code, paste ALL of this in.
	2. Then paste ALL_IN_ONE_CLIENT into a LocalScript inside
	   StarterPlayer -> StarterPlayerScripts.
	3. Press Play. Done!
]]

-- #################### GameConfig ####################
local __GameConfig = (function()
--[[
	GameConfig.lua
	Every tunable number in the game lives here. Designers edit this file only.
]]

local GameConfig = {}

GameConfig.Combat = {
	BaseWalkSpeed = 22,
	BlockWalkSpeed = 10,

	M1Damage = { 5, 5, 6, 10 },
	M1Windup = { 0.10, 0.10, 0.12, 0.20 },
	M1Range = 7.5,
	M1ComboReset = 1.6,

	M2Damage = 14,
	M2Windup = 0.35,
	M2Range = 8.5,
	M2Cooldown = 6,
	M2Stun = 1.6,

	BlockMultiplier = 0.22,
	BlockBreakStun = 2.2,

	DashSpeed = 92,
	DashDuration = 0.22,
	DashCooldown = 1.4,

	FinisherLauncherUp = 95,
	FinisherSlamDown = 120,

	KnockbackPower = 45,
	HitStun = 0.45,
}

GameConfig.Meter = {
	Max = 100,
	OnDeal = 0.45,
	OnTake = 0.30,
	ComboBonus = 0.02,
}

GameConfig.Ultimate = {
	Name = "WORLD SHATTER",
	Key = Enum.KeyCode.G,
	ChargeTime = 2.4,
	Radius = 260,
	Damage = 65,
	RagdollTime = 4,
	FlingPower = 340,
	MaxPartsDestroyed = 450,
	MaxPartSize = 90,
}

GameConfig.Colors = {
	Primary = Color3.fromRGB(255, 85, 85),
	Secondary = Color3.fromRGB(138, 92, 255),
	Ultimate = Color3.fromRGB(255, 150, 40),
	Shockwave = Color3.fromRGB(255, 120, 90),
	Hit = Color3.fromRGB(255, 240, 130),
	Crit = Color3.fromRGB(255, 70, 70),
	Beam = Color3.fromRGB(160, 120, 255),
	UIBackground = Color3.fromRGB(12, 12, 18),
	UIStroke = Color3.fromRGB(255, 255, 255),
	Health = Color3.fromRGB(90, 220, 120),
	HealthLow = Color3.fromRGB(235, 70, 70),
}

GameConfig.Sounds = {
	Punch = "rbxasset://sounds/swordslash.wav",
	Heavy = "rbxasset://sounds/swordlunge.wav",
	Hit = "rbxasset://sounds/snap.mp3",
	UI = "rbxasset://sounds/electronicpingshort.wav",
	Click = "rbxasset://sounds/button.wav",
	Explosion = "rbxassetid://165969964",
	UltimateRoar = "rbxassetid://9120386436",
}

GameConfig.CharacterBlacklist = { "Baseplate", "SpawnLocation" }

return GameConfig
end)()

-- #################### Signal ####################
local __Signal = (function()
--[[
	Signal.lua
	Lightweight dependency-free signal implementation (FastSignal-style).
	Used everywhere instead of BindableEvents for zero-latency, typed callbacks.
]]

local Signal = {}
Signal.__index = Signal

local Connection = {}
Connection.__index = Connection

function Connection.new(signal, fn)
	local self = setmetatable({}, Connection)
	self._signal = signal
	self._fn = fn
	self.Connected = true
	return self
end

function Connection:Disconnect()
	if not self.Connected then
		return
	end
	self.Connected = false
	local handlers = self._signal._handlers
	for i = 1, #handlers do
		if handlers[i] == self then
			table.remove(handlers, i)
			break
		end
	end
end

Connection.Destroy = Connection.Disconnect

function Signal.new()
	local self = setmetatable({}, Signal)
	self._handlers = {}
	self._waitQueue = {}
	return self
end

function Signal:Connect(fn)
	assert(type(fn) == "function", "Signal:Connect expects a function")
	local connection = Connection.new(self, fn)
	table.insert(self._handlers, connection)
	return connection
end

function Signal:Once(fn)
	local connection
	connection = self:Connect(function(...)
		connection:Disconnect()
		fn(...)
	end)
	return connection
end

function Signal:Fire(...)
	local args = table.pack(...)
	for _, connection in ipairs(table.clone(self._handlers)) do
		if connection.Connected then
			task.spawn(connection._fn, table.unpack(args, 1, args.n))
		end
	end
	local queue = self._waitQueue
	if #queue > 0 then
		self._waitQueue = {}
		for _, thread in ipairs(queue) do
			task.spawn(thread, table.unpack(args, 1, args.n))
		end
	end
end

function Signal:Wait()
	table.insert(self._waitQueue, coroutine.running())
	return coroutine.yield()
end

function Signal:DisconnectAll()
	for _, connection in ipairs(self._handlers) do
		connection.Connected = false
	end
	table.clear(self._handlers)
end

Signal.Destroy = Signal.DisconnectAll

return Signal
end)()

-- #################### Spring ####################
local __Spring = (function()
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
end)()

-- #################### Remotes ####################
local __Remotes = (function()
--[[
	Remotes.lua
	Central remote registry. The server calls Remotes.InitServer() once;
	every client resolves remotes through Remotes.Get(name).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = {}

local FOLDER_NAME = "UBRemotes"

local REMOTE_NAMES = {
	"CombatRequest", -- client -> server : validated combat actions
	"StateUpdate",   -- server -> client : meter, combo, knockback, barrage data
	"VFX",           -- server -> all clients : replicated visual effects
	"DeathEvent",    -- server -> all clients : kill feed / ragdoll on death
}

local function getFolder()
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if not folder and RunService:IsClient() then
		folder = ReplicatedStorage:WaitForChild(FOLDER_NAME, 30)
	end
	return folder
end

function Remotes.InitServer()
	assert(RunService:IsServer(), "Remotes.InitServer is server-only")
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end
	for _, name in ipairs(REMOTE_NAMES) do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end
	return folder
end

function Remotes.Get(name)
	assert(table.find(REMOTE_NAMES, name), ("Unknown remote '%s'"):format(tostring(name)))
	local folder = getFolder()
	assert(folder, "UBRemotes folder missing; server never initialized")
	return folder:WaitForChild(name)
end

return Remotes
end)()

-- #################### Moves ####################
local __Moves = (function()
--[[
	Moves.lua
	Data-driven move definitions. The client reads these for cooldowns/keybinds,
	the server reads them for damage/validation, VFX reads them for styling.
]]

local GameConfig = __GameConfig

local Moves = {}

Moves.Order = { "Move1", "Move2", "Move3", "Move4" }

Moves.Move1 = {
	Name = "Crimson Slash",
	Key = Enum.KeyCode.One,
	Cooldown = 8,
	Damage = 20,
	Windup = 0.32,
	Range = 18,
	HitboxSize = Vector3.new(9, 7, 12),
	HitboxOffset = CFrame.new(0, 0, -6),
	Knockback = 65,
	Stun = 1.2,
	Color = GameConfig.Colors.Primary,
	Description = "Blink forward with a devastating cleave.",
}

Moves.Move2 = {
	Name = "Meteor Fist",
	Key = Enum.KeyCode.Two,
	Cooldown = 14,
	Windup = 0.62,
	Radius = 15,
	Damage = 26,
	Knockback = 85,
	UpKnockback = 70,
	Stun = 1.5,
	Color = GameConfig.Colors.Ultimate,
	Description = "Leap into the sky and crater the earth.",
}

Moves.Move3 = {
	Name = "Void Barrage",
	Key = Enum.KeyCode.Three,
	Cooldown = 18,
	Ticks = 8,
	TickDamage = 4,
	FinalDamage = 10,
	TargetRange = 45,
	TickInterval = 0.14,
	TeleportRadius = 7,
	FinalKnockback = 90,
	Color = GameConfig.Colors.Secondary,
	Description = "Shatter space and strike from every angle.",
}

Moves.Move4 = {
	Name = "Heaven Piercer",
	Key = Enum.KeyCode.Four,
	Cooldown = 20,
	Damage = 32,
	Windup = 0.5,
	BeamLength = 130,
	ImpactRadius = 11,
	Knockback = 55,
	Color = GameConfig.Colors.Beam,
	Description = "Fire a piercing beam of concentrated aura.",
}

function Moves.GetByKey(keyCode)
	for _, id in ipairs(Moves.Order) do
		if Moves[id].Key == keyCode then
			return id, Moves[id]
		end
	end
	return nil
end

return Moves
end)()

-- #################### Hitbox ####################
local __Hitbox = (function()
--[[
	Hitbox.lua
	Spatial-query hitbox engine built on GetPartBoundsInBox / GetPartBoundsInRadius.
	Polls over a duration, deduplicates characters, fires a Signal per hit.
	Used by the server for authoritative damage.
]]

local Signal = __Signal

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
end)()

-- #################### AnimationData ####################
local __AnimationData = (function()
--[[
	AnimationData.lua
	Animation registry. If you upload real Roblox animations, paste their IDs
	here and they take priority automatically. Id = 0 means the procedural
	Motor6D animator (ProceduralAnim) plays a hand-authored pose instead --
	so the game looks alive out of the box with zero asset uploads.
]]

local AnimationData = {
	M1_1 = { Id = 0, Priority = Enum.AnimationPriority.Action, Loop = false },
	M1_2 = { Id = 0, Priority = Enum.AnimationPriority.Action, Loop = false },
	M1_3 = { Id = 0, Priority = Enum.AnimationPriority.Action, Loop = false },
	M1_4 = { Id = 0, Priority = Enum.AnimationPriority.Action2, Loop = false },
	M1_Launcher = { Id = 0, Priority = Enum.AnimationPriority.Action2, Loop = false },
	M1_Slam = { Id = 0, Priority = Enum.AnimationPriority.Action2, Loop = false },
	M2 = { Id = 0, Priority = Enum.AnimationPriority.Action2, Loop = false },
	Block = { Id = 0, Priority = Enum.AnimationPriority.Movement, Loop = true },
	Dash = { Id = 0, Priority = Enum.AnimationPriority.Action, Loop = false },
	Move1 = { Id = 0, Priority = Enum.AnimationPriority.Action2, Loop = false },
	Move2_Jump = { Id = 0, Priority = Enum.AnimationPriority.Action2, Loop = false },
	Move2_Slam = { Id = 0, Priority = Enum.AnimationPriority.Action3, Loop = false },
	Move3 = { Id = 0, Priority = Enum.AnimationPriority.Action2, Loop = false },
	Move4_Charge = { Id = 0, Priority = Enum.AnimationPriority.Action2, Loop = false },
	Move4_Fire = { Id = 0, Priority = Enum.AnimationPriority.Action3, Loop = false },
	Ultimate_Charge = { Id = 0, Priority = Enum.AnimationPriority.Action4, Loop = false },
	Ultimate_Blast = { Id = 0, Priority = Enum.AnimationPriority.Action4, Loop = false },
}

return AnimationData
end)()

-- #################### ProceduralAnim ####################
local __ProceduralAnim = (function()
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
end)()

-- #################### CombatService ####################
local __CombatService = (function()
--[[
	CombatService.lua
	Authoritative combat brain. NEVER trusts the client:
	  * rate-limits every request
	  * owns all cooldowns, combo windows, stun and block state
	  * runs hitboxes server-side and resolves damage itself
	  * replication of feel (knockback, barrage teleports) goes through
	    StateUpdate to the owning client, which owns its character physics
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = __GameConfig
local Moves = __Moves
local Hitbox = __Hitbox
local Remotes = __Remotes

local CombatService = {}

local combatRequest
local stateUpdate
local vfxRemote

local PlayerData = {}
local BarrageState = {}

local function newData()
	return {
		Meter = 0,
		Combo = 0,
		ComboExpire = 0,
		LastRequest = 0,
		LastM1 = 0,
		Cooldowns = {},
		Blocking = false,
		LastAttacker = nil,
		UltimateActive = false,
	}
end

function CombatService.GetPlayerData(player)
	return PlayerData[player]
end

function CombatService.SendState(player, payload)
	stateUpdate:FireClient(player, payload)
end

function CombatService.BroadcastVFX(kind, payload)
	vfxRemote:FireAllClients(kind, payload)
end

function CombatService.SetMeter(player, value)
	local data = PlayerData[player]
	if not data then
		return
	end
	data.Meter = math.clamp(value, 0, GameConfig.Meter.Max)
	player:SetAttribute("UltimateMeter", data.Meter)
	CombatService.SendState(player, { Type = "Meter", Value = data.Meter })
end

function CombatService.AddMeter(player, amount)
	local data = PlayerData[player]
	if not data then
		return
	end
	CombatService.SetMeter(player, data.Meter + amount)
end

local function isPlayerCharacter(model)
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character == model then
			return player
		end
	end
	return nil
end

local function applyKnockback(victimModel, velocity)
	local victimPlayer = isPlayerCharacter(victimModel)
	if victimPlayer then
		CombatService.SendState(victimPlayer, { Type = "Knockback", Velocity = velocity })
	else
		local root = victimModel:FindFirstChild("HumanoidRootPart")
		if root then
			root.AssemblyLinearVelocity = velocity
		end
	end
end

local function setStunned(victimModel, duration)
	victimModel:SetAttribute("Stunned", true)
	task.delay(duration, function()
		if victimModel.Parent and victimModel:GetAttribute("Stunned") then
			victimModel:SetAttribute("Stunned", false)
		end
	end)
end

local function setRagdolled(victimModel, duration)
	victimModel:SetAttribute("Ragdolled", true)
	task.delay(duration, function()
		if victimModel.Parent then
			victimModel:SetAttribute("Ragdolled", false)
		end
	end)
end

function CombatService.DealDamage(attackerPlayer, victimModel, damage, opts)
	opts = opts or {}
	local victimHumanoid = victimModel:FindFirstChildOfClass("Humanoid")
	if not victimHumanoid or victimHumanoid.Health <= 0 then
		return false
	end

	local victimPlayer = isPlayerCharacter(victimModel)
	local victimData = victimPlayer and PlayerData[victimPlayer]

	local finalDamage = damage
	local blocked = false

	if victimData and victimData.Blocking and not opts.BreakBlock then
		blocked = true
		finalDamage = damage * GameConfig.Combat.BlockMultiplier
	elseif victimData and victimData.Blocking and opts.BreakBlock then
		victimData.Blocking = false
		victimModel:SetAttribute("Blocking", false)
		setStunned(victimModel, GameConfig.Combat.BlockBreakStun)
		CombatService.BroadcastVFX("GuardBreak", { Position = victimHumanoid.RootPart and victimHumanoid.RootPart.Position })
	end

	victimHumanoid:TakeDamage(finalDamage)

	if victimPlayer then
		CombatService.AddMeter(victimPlayer, finalDamage * GameConfig.Meter.OnTake)
	end

	local attackerData = attackerPlayer and PlayerData[attackerPlayer]
	if attackerData then
		local bonus = (blocked and 0 or 1) * (GameConfig.Meter.OnDeal + (attackerData.Combo * GameConfig.Meter.ComboBonus))
		CombatService.AddMeter(attackerPlayer, finalDamage * bonus)
		attackerData.LastAttacker = victimModel
		if not blocked then
			attackerData.Combo += 1
			attackerData.ComboExpire = os.clock() + GameConfig.Combat.M1ComboReset
			CombatService.SendState(attackerPlayer, { Type = "Combo", Count = attackerData.Combo })
		end
		local root = victimHumanoid.RootPart
		CombatService.SendState(attackerPlayer, {
			Type = "DamageDealt",
			Position = root and root.Position,
			Amount = math.floor(finalDamage + 0.5),
			Crit = opts.Crit == true,
			Blocked = blocked,
		})
	end

	if not blocked then
		if opts.Knockback then
			applyKnockback(victimModel, opts.Knockback)
		end
		if opts.Stun then
			setStunned(victimModel, opts.Stun)
		end
		if opts.RagdollTime then
			setRagdolled(victimModel, opts.RagdollTime)
		end
		local root = victimHumanoid.RootPart
		if root then
			CombatService.BroadcastVFX("HitSpark", {
				Position = root.Position,
				Crit = opts.Crit == true,
			})
		end
	end

	return true
end

local function directionTo(fromRoot, victimRoot)
	local delta = victimRoot.Position - fromRoot.Position
	local flat = Vector3.new(delta.X, 0, delta.Z)
	if flat.Magnitude < 0.05 then
		return fromRoot.CFrame.LookVector
	end
	return flat.Unit
end

--------------------------------------------------------------------
-- M1 combo
--------------------------------------------------------------------

local function handleM1(player, data, request)
	local pData = PlayerData[player]
	local now = os.clock()
	if now - pData.LastM1 > GameConfig.Combat.M1ComboReset then
		pData.Combo = 0
	end

	local comboIndex = math.clamp(tonumber(request.ComboIndex) or 1, 1, 4)
	if comboIndex ~= pData.Combo + 1 then
		comboIndex = 1
		pData.Combo = 0
	end
	if now - pData.LastM1 < 0.22 then
		return
	end

	pData.Combo = comboIndex
	pData.LastM1 = now

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) or humanoid.Health <= 0 then
		return
	end

	local windup = GameConfig.Combat.M1Windup[comboIndex]
	task.delay(windup, function()
		if not root.Parent or humanoid.Health <= 0 then
			return
		end
		local box = Hitbox.new({
			Character = character,
			Size = Vector3.new(7, 7, GameConfig.Combat.M1Range + 4),
			Offset = CFrame.new(0, 0, -(GameConfig.Combat.M1Range / 2 + 1)),
			Duration = 0.12,
		})
		box.OnHit:Connect(function(victim, victimHumanoid, victimRoot)
			local dir = directionTo(root, victimRoot)
			local opts = {
				Knockback = dir * GameConfig.Combat.KnockbackPower + Vector3.new(0, 8, 0),
				Stun = GameConfig.Combat.HitStun,
			}
			if comboIndex == 4 then
				if request.Launch then
					opts.Knockback = Vector3.new(dir.X * 25, GameConfig.Combat.FinisherLauncherUp, dir.Z * 25)
					opts.RagdollTime = 1.2
					CombatService.BroadcastVFX("Shockwave", { Position = victimRoot.Position, Size = 14, Color = GameConfig.Colors.Primary })
				elseif request.Slam then
					opts.Knockback = Vector3.new(0, -GameConfig.Combat.FinisherSlamDown, 0)
					opts.RagdollTime = 1.2
					CombatService.BroadcastVFX("Shockwave", { Position = victimRoot.Position, Size = 14, Color = GameConfig.Colors.Primary })
				else
					opts.Knockback = dir * 70 + Vector3.new(0, 18, 0)
					opts.RagdollTime = 0.9
				end
				opts.Crit = true
			end
			CombatService.DealDamage(player, victim, GameConfig.Combat.M1Damage[comboIndex], opts)
		end)
		box:Start()
		box:Destroy()
	end)
end

--------------------------------------------------------------------
-- M2 heavy (block breaker)
--------------------------------------------------------------------

local function handleM2(player)
	local pData = PlayerData[player]
	local now = os.clock()
	if now - (pData.Cooldowns.M2 or 0) < GameConfig.Combat.M2Cooldown then
		return
	end
	pData.Cooldowns.M2 = now

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) or humanoid.Health <= 0 then
		return
	end

	task.delay(GameConfig.Combat.M2Windup, function()
		if not root.Parent or humanoid.Health <= 0 then
			return
		end
		local box = Hitbox.new({
			Character = character,
			Size = Vector3.new(9, 9, GameConfig.Combat.M2Range + 5),
			Offset = CFrame.new(0, 0, -(GameConfig.Combat.M2Range / 2 + 1)),
			Duration = 0.15,
		})
		box.OnHit:Connect(function(victim, _, victimRoot)
			local dir = directionTo(root, victimRoot)
			CombatService.DealDamage(player, victim, GameConfig.Combat.M2Damage, {
				Knockback = dir * 80 + Vector3.new(0, 30, 0),
				Stun = GameConfig.Combat.M2Stun,
				BreakBlock = true,
				Crit = true,
			})
			CombatService.BroadcastVFX("Shockwave", { Position = victimRoot.Position, Size = 10, Color = GameConfig.Colors.Secondary })
		end)
		box:Start()
		box:Destroy()
	end)
end

--------------------------------------------------------------------
-- Moves
--------------------------------------------------------------------

local function moveOnCooldown(player, id)
	local pData = PlayerData[player]
	local now = os.clock()
	local cd = Moves[id].Cooldown
	if now - (pData.Cooldowns[id] or 0) < cd then
		return true
	end
	pData.Cooldowns[id] = now
	CombatService.SendState(player, { Type = "Cooldown", Move = id, Duration = cd })
	return false
end

local function handleMove1(player)
	if moveOnCooldown(player, "Move1") then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	task.delay(Moves.Move1.Windup, function()
		if not root.Parent then
			return
		end
		CombatService.BroadcastVFX("Slash", {
			CFrame = root.CFrame * CFrame.new(0, 0, -Moves.Move1.Range / 2) * CFrame.Angles(0, 0, math.rad(45)),
			Size = Vector3.new(14, 1.2, 14),
			Color = Moves.Move1.Color,
		})
		local box = Hitbox.new({
			Character = character,
			Size = Moves.Move1.HitboxSize,
			Offset = Moves.Move1.HitboxOffset,
			Duration = 0.18,
		})
		box.OnHit:Connect(function(victim, _, victimRoot)
			local dir = directionTo(root, victimRoot)
			CombatService.DealDamage(player, victim, Moves.Move1.Damage, {
				Knockback = dir * Moves.Move1.Knockback + Vector3.new(0, 25, 0),
				Stun = Moves.Move1.Stun,
				RagdollTime = 1.1,
				Crit = true,
			})
			CombatService.BroadcastVFX("Shockwave", { Position = victimRoot.Position, Size = 16, Color = Moves.Move1.Color })
		end)
		box:Start()
		box:Destroy()
	end)
end

local function handleMove2(player)
	if moveOnCooldown(player, "Move2") then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) then
		return
	end
	CombatService.SendState(player, { Type = "Leap", Power = 75, Forward = 28 })
	task.delay(Moves.Move2.Windup, function()
		if not root.Parent or humanoid.Health <= 0 then
			return
		end
		local origin = root.Position
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.FilterDescendantsInstances = { character }
		local ray = workspace:Raycast(origin, Vector3.new(0, -80, 0), rayParams)
		local impact = ray and ray.Position or (origin - Vector3.new(0, 40, 0))

		CombatService.BroadcastVFX("Crater", { Position = impact + Vector3.new(0, 0.5, 0), Radius = Moves.Move2.Radius, Color = Moves.Move2.Color })
		CombatService.BroadcastVFX("Shockwave", { Position = impact, Size = Moves.Move2.Radius * 2.2, Color = Moves.Move2.Color })

		local parts = Hitbox.SphereQuery(impact, Moves.Move2.Radius, { character })
		local damaged = {}
		for _, part in ipairs(parts) do
			local model = part:FindFirstAncestorOfClass("Model")
			if model and not damaged[model] and model ~= character then
				damaged[model] = true
				local victimHumanoid = model:FindFirstChildOfClass("Humanoid")
				if victimHumanoid and victimHumanoid.Health > 0 then
					local victimRoot = model:FindFirstChild("HumanoidRootPart")
					local dir = victimRoot and directionTo(root, victimRoot) or Vector3.new(0, 0, 0)
					CombatService.DealDamage(player, model, Moves.Move2.Damage, {
						Knockback = Vector3.new(dir.X * Moves.Move2.Knockback, Moves.Move2.UpKnockback, dir.Z * Moves.Move2.Knockback),
						Stun = Moves.Move2.Stun,
						RagdollTime = 1.4,
						Crit = true,
					})
				end
			end
		end
	end)
end

local function handleMove3(player)
	if moveOnCooldown(player, "Move3") then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	local best, bestDist = nil, Moves.Move3.TargetRange
	for _, victim in ipairs(workspace:GetChildren()) do
		if victim:IsA("Model") and victim ~= character then
			local victimHumanoid = victim:FindFirstChildOfClass("Humanoid")
			local victimRoot = victim:FindFirstChild("HumanoidRootPart")
			if victimHumanoid and victimHumanoid.Health > 0 and victimRoot then
				local dist = (victimRoot.Position - root.Position).Magnitude
				if dist < bestDist then
					best, bestDist = victim, dist
				end
			end
		end
	end
	if not best then
		local pData = PlayerData[player]
		pData.Cooldowns.Move3 = 0
		return
	end

	BarrageState[player] = { Target = best, TicksLeft = Moves.Move3.Ticks, FinalPending = true, LastTick = 0, Started = os.clock() }
	CombatService.SendState(player, { Type = "Barrage", Target = best, Ticks = Moves.Move3.Ticks, Interval = Moves.Move3.TickInterval })
end

local function handleBarrageTick(player, request)
	local state = BarrageState[player]
	if not state then
		return
	end
	if os.clock() - state.Started > 12 then
		BarrageState[player] = nil
		return
	end
	local target = state.Target
	local victimHumanoid = target and target:FindFirstChildOfClass("Humanoid")
	local victimRoot = target and target:FindFirstChild("HumanoidRootPart")
	local character = player.Character
	if not (victimHumanoid and victimHumanoid.Health > 0 and victimRoot and character) then
		BarrageState[player] = nil
		return
	end

	local now = os.clock()
	if now - state.LastTick < Moves.Move3.TickInterval * 0.5 then
		return
	end
	state.LastTick = now

	if request.Final and state.FinalPending then
		state.FinalPending = false
		BarrageState[player] = nil
		CombatService.DealDamage(player, target, Moves.Move3.FinalDamage, {
			Knockback = (victimRoot.Position - character.HumanoidRootPart.Position).Unit * Moves.Move3.FinalKnockback + Vector3.new(0, 40, 0),
			Stun = 1.4,
			RagdollTime = 1.3,
			Crit = true,
		})
		CombatService.BroadcastVFX("Shockwave", { Position = victimRoot.Position, Size = 22, Color = Moves.Move3.Color })
	else
		if state.TicksLeft <= 0 then
			return
		end
		state.TicksLeft -= 1
		CombatService.DealDamage(player, target, Moves.Move3.TickDamage, {
			Stun = 0.35,
		})
		CombatService.BroadcastVFX("Slash", {
			CFrame = CFrame.new(victimRoot.Position) * CFrame.Angles(math.rad(math.random(-70, 70)), math.rad(math.random(-90, 90)), math.rad(math.random(-70, 70))),
			Size = Vector3.new(8, 0.8, 8),
			Color = Moves.Move3.Color,
		})
	end
end

local function handleMove4(player, request)
	if moveOnCooldown(player, "Move4") then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) then
		return
	end

	local dir = request.Direction
	if typeof(dir) ~= "Vector3" or dir.Magnitude < 0.1 then
		dir = root.CFrame.LookVector
	end
	dir = dir.Unit

	task.delay(Moves.Move4.Windup, function()
		if not root.Parent or humanoid.Health <= 0 then
			return
		end
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.FilterDescendantsInstances = { character }

		local origin = root.Position + dir * 3
		local ray = workspace:Raycast(origin, dir * Moves.Move4.BeamLength, rayParams)
		local endpoint = ray and ray.Position or (origin + dir * Moves.Move4.BeamLength)

		CombatService.BroadcastVFX("Beam", {
			Start = origin,
			Finish = endpoint,
			Color = Moves.Move4.Color,
			Radius = 2.4,
		})

		local parts = Hitbox.SphereQuery(endpoint, Moves.Move4.ImpactRadius, { character })
		local damaged = {}
		for _, part in ipairs(parts) do
			local model = part:FindFirstAncestorOfClass("Model")
			if model and not damaged[model] and model ~= character then
				damaged[model] = true
				if model:FindFirstChildOfClass("Humanoid") then
					local victimRoot = model:FindFirstChild("HumanoidRootPart")
					local away = victimRoot and directionTo(root, victimRoot) or dir
					CombatService.DealDamage(player, model, Moves.Move4.Damage, {
						Knockback = away * Moves.Move4.Knockback + Vector3.new(0, 20, 0),
						Stun = 1.2,
						RagdollTime = 1.1,
						Crit = true,
					})
				end
			end
		end
	end)
end

--------------------------------------------------------------------
-- Training dummies (let players charge their ultimate solo)
--------------------------------------------------------------------

local DUMMY_OFFSETS = {
	Vector3.new(7, 3.5, -10),
	Vector3.new(-7, 3.5, -10),
	Vector3.new(0, 3.5, -16),
	Vector3.new(13, 3.5, -16),
}

local function makeJoint(name, part0, part1, c0, c1)
	local motor = Instance.new("Motor6D")
	motor.Name = name
	motor.Part0 = part0
	motor.Part1 = part1
	motor.C0 = c0
	motor.C1 = c1
	motor.Parent = part0
	return motor
end

local function buildDummy(position)
	local model = Instance.new("Model")
	model.Name = "TrainingDummy"

	local rootPart = Instance.new("Part")
	rootPart.Name = "HumanoidRootPart"
	rootPart.Size = Vector3.new(2, 2, 1)
	rootPart.Transparency = 1
	rootPart.CanCollide = false
	rootPart.CFrame = CFrame.new(position)

	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(2, 2, 1)
	torso.Color = Color3.fromRGB(130, 130, 145)
	torso.Material = Enum.Material.SmoothPlastic

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Shape = Enum.PartType.Ball
	head.Size = Vector3.new(1.4, 1.4, 1.4)
	head.Color = Color3.fromRGB(235, 200, 160)

	local function limb(name, offsetX, offsetY, size)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Color = Color3.fromRGB(90, 90, 105)
		part.CanCollide = false
		part.CFrame = rootPart.CFrame * CFrame.new(offsetX, offsetY, 0)
		part.Parent = model
		return part
	end

	limb("Left Arm", -1.5, 0, Vector3.new(1, 2, 1))
	limb("Right Arm", 1.5, 0, Vector3.new(1, 2, 1))
	limb("Left Leg", -0.5, -2, Vector3.new(1, 2, 1))
	limb("Right Leg", 0.5, -2, Vector3.new(1, 2, 1))

	torso.CFrame = rootPart.CFrame
	head.CFrame = rootPart.CFrame * CFrame.new(0, 1.5, 0)
	torso.Parent = model
	head.Parent = model
	rootPart.Parent = model

	local rad = math.pi / 2
	makeJoint("RootJoint", rootPart, torso, CFrame.Angles(-rad, 0, rad), CFrame.Angles(-rad, 0, rad))
	makeJoint("Neck", torso, head, CFrame.new(0, 1, 0) * CFrame.Angles(-rad, 0, math.pi), CFrame.new(0, -0.5, 0) * CFrame.Angles(-rad, 0, math.pi))
	makeJoint("Right Shoulder", torso, model:FindFirstChild("Right Arm"),
		CFrame.new(1, 0.5, 0) * CFrame.Angles(0, rad, 0), CFrame.new(-0.5, 0.5, 0) * CFrame.Angles(0, rad, 0))
	makeJoint("Left Shoulder", torso, model:FindFirstChild("Left Arm"),
		CFrame.new(-1, 0.5, 0) * CFrame.Angles(0, -rad, 0), CFrame.new(0.5, 0.5, 0) * CFrame.Angles(0, -rad, 0))
	makeJoint("Right Hip", torso, model:FindFirstChild("Right Leg"),
		CFrame.new(1, -1, 0) * CFrame.Angles(0, rad, 0), CFrame.new(0.5, 1, 0) * CFrame.Angles(0, rad, 0))
	makeJoint("Left Hip", torso, model:FindFirstChild("Left Leg"),
		CFrame.new(-1, -1, 0) * CFrame.Angles(0, -rad, 0), CFrame.new(-0.5, 1, 0) * CFrame.Angles(0, -rad, 0))

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = 250
	humanoid.Health = 250
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
	humanoid.Parent = model

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(120, 26)
	billboard.StudsOffset = Vector3.new(0, 2.4, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = head
	billboard.Parent = head
	local tag = Instance.new("TextLabel")
	tag.Size = UDim2.fromScale(1, 1)
	tag.BackgroundTransparency = 1
	tag.Font = Enum.Font.GothamBold
	tag.Text = "TRAINING DUMMY"
	tag.TextSize = 13
	tag.TextColor3 = Color3.fromRGB(255, 200, 120)
	tag.TextStrokeTransparency = 0.4
	tag.Parent = billboard

	model.PrimaryPart = rootPart
	model.Parent = workspace

	humanoid.Died:Connect(function()
		task.wait(2.5)
		if model.Parent then
			model:Destroy()
		end
		task.wait(1)
		buildDummy(position)
	end)

	return model
end

local function spawnTrainingDummies()
	local spawnAnchor = workspace:FindFirstChild("SpawnLocation")
		 or workspace:FindFirstChild("Baseplate")
	local origin = spawnAnchor and spawnAnchor.Position or Vector3.zero
	for _, offset in ipairs(DUMMY_OFFSETS) do
		buildDummy(origin + offset)
	end
end

--------------------------------------------------------------------
-- Request router
--------------------------------------------------------------------

local function onCombatRequest(player, request)
	if typeof(request) ~= "table" or type(request.Action) ~= "string" then
		return
	end

	local pData = PlayerData[player]
	if not pData then
		return
	end

	local now = os.clock()
	if now - pData.LastRequest < 0.03 then
		return
	end
	pData.LastRequest = now

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	if character:GetAttribute("Stunned") or character:GetAttribute("Ragdolled") then
		return
	end

	local action = request.Action
	if action == "M1" then
		handleM1(player, pData, request)
	elseif action == "M2" then
		handleM2(player)
	elseif action == "Block" then
		pData.Blocking = request.Enabled == true
		character:SetAttribute("Blocking", pData.Blocking)
	elseif action == "Move1" then
		handleMove1(player)
	elseif action == "Move2" then
		handleMove2(player)
	elseif action == "Move3" then
		handleMove3(player)
	elseif action == "BarrageTick" then
		handleBarrageTick(player, request)
	elseif action == "Move4" then
		handleMove4(player, request)
	end
end

--------------------------------------------------------------------
-- Lifecycle
--------------------------------------------------------------------

local function onCharacterAdded(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	local pData = PlayerData[player]
	pData.Blocking = false
	pData.Combo = 0
	character:SetAttribute("Blocking", false)
	humanoid.WalkSpeed = GameConfig.Combat.BaseWalkSpeed

	humanoid.Died:Connect(function()
		CombatService.BroadcastVFX("Death", { Position = character:GetPivot().Position })
		if pData.LastAttacker and pData.LastAttacker.Parent then
			local killer = isPlayerCharacter(pData.LastAttacker)
			if killer then
				CombatService.AddMeter(killer, 10)
				local stats = killer:FindFirstChild("leaderstats")
				local kos = stats and stats:FindFirstChild("KOs")
				if kos then
					kos.Value += 1
				end
			end
		end
		pData.LastAttacker = nil
	end)
end

function CombatService.Init()
	combatRequest = Remotes.Get("CombatRequest")
	stateUpdate = Remotes.Get("StateUpdate")
	vfxRemote = Remotes.Get("VFX")

	combatRequest.OnServerEvent:Connect(onCombatRequest)

	Players.PlayerAdded:Connect(function(player)
		PlayerData[player] = newData()
		player:SetAttribute("UltimateMeter", 0)

		local stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		local kos = Instance.new("IntValue")
		kos.Name = "KOs"
		kos.Value = 0
		kos.Parent = stats
		stats.Parent = player

		player.CharacterAdded:Connect(function(character)
			onCharacterAdded(player, character)
		end)
		if player.Character then
			onCharacterAdded(player, player.Character)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		PlayerData[player] = nil
		BarrageState[player] = nil
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		if not PlayerData[player] then
			PlayerData[player] = newData()
			player.CharacterAdded:Connect(function(character)
				onCharacterAdded(player, character)
			end)
		end
	end

	spawnTrainingDummies()
end

return CombatService
end)()

-- #################### UltimateService ####################
local __UltimateService = (function()
--[[
	UltimateService.lua
	The G-key world ender: "WORLD SHATTER".
	Validates the meter server-side, then executes a multi-phase cinematic:
	charge -> blast -> map destruction -> mass damage/ragdoll/fling.
	Map destruction unanchors real geometry and flings it into the sky.
]]

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameConfig = __GameConfig
local Remotes = __Remotes

local UltimateService = {}

local combatRequest
local combatService

local Ultimate = GameConfig.Ultimate

local function isProtected(part)
	for _, name in ipairs(GameConfig.CharacterBlacklist) do
		if part.Name == name then
			return true
		end
	end
	return false
end

local function darkenWorld(duration)
	local originalBrightness = Lighting.Brightness
	local originalFogEnd = Lighting.FogEnd
	local tweenIn = TweenService:Create(Lighting, TweenInfo.new(duration * 0.4, Enum.EasingStyle.Quad), {
		Brightness = 0.15,
		FogEnd = 400,
		FogColor = Color3.fromRGB(30, 5, 5),
	})
	tweenIn:Play()
	task.delay(duration + 2, function()
		TweenService:Create(Lighting, TweenInfo.new(4, Enum.EasingStyle.Quad), {
			Brightness = originalBrightness,
			FogEnd = originalFogEnd,
		}):Play()
	end)
end

local function destroyMap(epicenter)
	local characters = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end

	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = characters
	params.MaxParts = Ultimate.MaxPartsDestroyed

	local parts = workspace:GetPartBoundsInRadius(epicenter, Ultimate.Radius, params)
	local flung = 0

	for _, part in ipairs(parts) do
		if flung >= Ultimate.MaxPartsDestroyed then
			break
		end
		if part.Anchored and part:IsA("BasePart") and not isProtected(part) then
			local size = part.Size
			if math.max(size.X, size.Y, size.Z) <= Ultimate.MaxPartSize then
				part.Anchored = false
				local away = (part.Position - epicenter)
				local horizontal = Vector3.new(away.X, 0, away.Z)
				if horizontal.Magnitude < 1 then
					horizontal = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
				end
				local falloff = 1 - math.clamp(away.Magnitude / Ultimate.Radius, 0, 1)
				part.AssemblyLinearVelocity = horizontal.Unit * Ultimate.FlingPower * (0.4 + falloff)
					+ Vector3.new(0, Ultimate.FlingPower * (0.5 + falloff * 0.8), 0)
				part.AssemblyAngularVelocity = Vector3.new(math.random(-14, 14), math.random(-14, 14), math.random(-14, 14))
				task.delay(math.random(14, 22), function()
					if part.Parent then
						part:Destroy()
					end
				end)
				flung += 1
			end
		end
	end

	return flung
end

local function onUltimateRequest(player)
	if not combatService then
		return
	end

	local data = combatService.GetPlayerData(player)
	if not data or data.UltimateActive or data.Meter < Ultimate.Max then
		return
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) or humanoid.Health <= 0 then
		return
	end
	if character:GetAttribute("Stunned") or character:GetAttribute("Ragdolled") then
		return
	end

	data.UltimateActive = true
	combatService.SetMeter(player, 0)

	local epicenter = root.Position
	combatService.BroadcastVFX("UltimateCharge", { Position = epicenter, Duration = Ultimate.ChargeTime })
	character:SetAttribute("Invulnerable", true)
	darkenWorld(Ultimate.ChargeTime)

	task.wait(Ultimate.ChargeTime)

	if not root.Parent or humanoid.Health <= 0 then
		data.UltimateActive = false
		character:SetAttribute("Invulnerable", false)
		return
	end

	epicenter = root.Position
	combatService.BroadcastVFX("UltimateBlast", { Position = epicenter, Radius = Ultimate.Radius })

	local destroyed = destroyMap(epicenter)

	local playerCharacters = {}
	for _, victim in ipairs(Players:GetPlayers()) do
		if victim.Character then
			playerCharacters[victim.Character] = true
		end
	end

	local function inRadius(model)
		local victimRoot = model:FindFirstChild("HumanoidRootPart")
		if not victimRoot then
			return false
		end
		return (victimRoot.Position - epicenter).Magnitude <= Ultimate.Radius
	end

	for _, victim in ipairs(Players:GetPlayers()) do
		if victim ~= player and victim.Character and inRadius(victim.Character) then
			local victimRoot = victim.Character:FindFirstChild("HumanoidRootPart")
			if victimRoot then
				local away = (victimRoot.Position - epicenter)
				local horizontal = Vector3.new(away.X, 0, away.Z)
				if horizontal.Magnitude < 1 then
					horizontal = Vector3.new(0, 0, 1)
				end
				combatService.DealDamage(player, victim.Character, Ultimate.Damage, {
					Knockback = horizontal.Unit * Ultimate.FlingPower * 0.8 + Vector3.new(0, Ultimate.FlingPower * 0.9, 0),
					Stun = Ultimate.RagdollTime,
					RagdollTime = Ultimate.RagdollTime,
					Crit = true,
				})
			end
		end
	end

	for _, model in ipairs(workspace:GetChildren()) do
		if model:IsA("Model") and not playerCharacters[model] and model ~= character then
			local victimHumanoid = model:FindFirstChildOfClass("Humanoid")
			if victimHumanoid and victimHumanoid.Health > 0 and inRadius(model) then
				local victimRoot = model:FindFirstChild("HumanoidRootPart")
				local away = victimRoot.Position - epicenter
				local horizontal = Vector3.new(away.X, 0, away.Z)
				if horizontal.Magnitude < 1 then
					horizontal = Vector3.new(0, 0, 1)
				end
				combatService.DealDamage(player, model, Ultimate.Damage, {
					Knockback = horizontal.Unit * Ultimate.FlingPower * 0.8 + Vector3.new(0, Ultimate.FlingPower * 0.9, 0),
					Stun = Ultimate.RagdollTime,
					Crit = true,
				})
			end
		end
	end

	character:SetAttribute("Invulnerable", false)

	task.delay(6, function()
		data.UltimateActive = false
	end)
end

function UltimateService.Init(CombatService)
	combatService = CombatService

	combatRequest = Remotes.Get("CombatRequest")

	combatRequest.OnServerEvent:Connect(function(player, request)
		if typeof(request) == "table" and request.Action == "Ultimate" then
			onUltimateRequest(player)
		end
	end)
end

return UltimateService
end)()

-- #################### MAIN (init.server) ####################
--[[
	init.server.lua
	Server bootstrap: initializes remotes and wires up the combat + ultimate services.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")


__Remotes.InitServer()

local CombatService = __CombatService
local UltimateService = __UltimateService

UltimateService.Init(CombatService)
CombatService.Init()

print("[UltimateBattlegrounds] Server systems online")
