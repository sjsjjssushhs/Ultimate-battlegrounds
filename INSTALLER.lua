--[[
	ULTIMATE BATTLEGROUNDS - ONE-CLICK INSTALLER
	HOW TO USE:
	1. Open your game place in Roblox Studio
	2. Open the Command Bar: View tab -> Command Bar
	3. Paste this ENTIRE script into the command bar and press Enter
	4. It creates every folder and script automatically. Press Play!
]]

local function make(className, name, parent, source)
	local existing = parent:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end
	local inst = Instance.new(className)
	inst.Name = name
	if source then
		inst.Source = source
	end
	inst.Parent = parent
	print("[Installer] Created " .. className .. " " .. name)
	return inst
end

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayerScripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
if not StarterPlayerScripts then
	StarterPlayerScripts = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
end

local sharedFolder = make("Folder", "UBShared", ReplicatedStorage)
make("ModuleScript", "GameConfig", sharedFolder, [===[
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
]===])
make("ModuleScript", "Moves", sharedFolder, [===[
--[[
	Moves.lua
	Data-driven move definitions. The client reads these for cooldowns/keybinds,
	the server reads them for damage/validation, VFX reads them for styling.
]]

local GameConfig = require(script.Parent.GameConfig)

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
]===])
make("ModuleScript", "Signal", sharedFolder, [===[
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
]===])
make("ModuleScript", "Spring", sharedFolder, [===[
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
]===])
make("ModuleScript", "Remotes", sharedFolder, [===[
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
]===])
make("ModuleScript", "Hitbox", sharedFolder, [===[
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
]===])
make("ModuleScript", "AnimationData", sharedFolder, [===[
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
]===])
make("ModuleScript", "ProceduralAnim", sharedFolder, [===[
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
]===])

local serverScript = make("Script", "UBServer", ServerScriptService, [===[
--[[
	init.server.lua
	Server bootstrap: initializes remotes and wires up the combat + ultimate services.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("UBShared")

require(shared.Remotes).InitServer()

local CombatService = require(script.CombatService)
local UltimateService = require(script.UltimateService)

UltimateService.Init(CombatService)
CombatService.Init()

print("[UltimateBattlegrounds] Server systems online")
]===])
make("ModuleScript", "CombatService", serverScript, [===[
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

local shared = ReplicatedStorage:WaitForChild("UBShared")
local GameConfig = require(shared.GameConfig)
local Moves = require(shared.Moves)
local Hitbox = require(shared.Hitbox)
local Remotes = require(shared.Remotes)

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
]===])
make("ModuleScript", "UltimateService", serverScript, [===[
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

local shared = ReplicatedStorage:WaitForChild("UBShared")
local GameConfig = require(shared.GameConfig)
local Remotes = require(shared.Remotes)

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
]===])

local clientScript = make("LocalScript", "UBClient", StarterPlayerScripts, [===[
--[[
	init.client.lua
	Client bootstrap: wires all controllers together with a dependency table.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("UBShared")
require(shared.Remotes).Get("VFX") -- ensure remotes exist before controllers bind

local deps = {}

deps.Camera = require(script.CameraController)
deps.VFX = require(script.VFXController)
deps.UI = require(script.UIController)
deps.State = require(script.StateController)
deps.Ragdoll = require(script.RagdollController)
deps.Animation = require(script.AnimationController)
deps.Combat = require(script.CombatController)

deps.Camera.Init()
deps.UI.Init()
deps.VFX.Init(deps)
deps.Animation.Init()
deps.State.Init(deps)
deps.Ragdoll.Init()
deps.Combat.Init(deps)

print("[UltimateBattlegrounds] Client systems online")
]===])
make("ModuleScript", "CombatController", clientScript, [===[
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
]===])
make("ModuleScript", "AnimationController", clientScript, [===[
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
]===])
make("ModuleScript", "CameraController", clientScript, [===[
--[[
	CameraController.lua
	Spring-driven camera effects: impact shake, FOV kicks, and depth blur.
	Everything is impulse-based so effects stack naturally.
]]

local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Spring = require(game:GetService("ReplicatedStorage"):WaitForChild("UBShared"):WaitForChild("Spring"))

local CameraController = {}

local camera = workspace.CurrentCamera
local shakeSpring
local fovSpring
local baseFOV = 70
local blur

local function ensureBlur()
	if blur and blur.Parent then
		return blur
	end
	blur = Lighting:FindFirstChild("UBCombatBlur")
	if not blur then
		blur = Instance.new("BlurEffect")
		blur.Name = "UBCombatBlur"
		blur.Size = 0
		blur.Parent = Lighting
	end
	return blur
end

function CameraController.Init()
	camera = workspace.CurrentCamera
	baseFOV = camera.FieldOfView
	shakeSpring = Spring.new(1.4, 0.55, 0)
	fovSpring = Spring.new(2.2, 0.75, 0)

	RunService:BindToRenderStep("UBCameraFX", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local shake = shakeSpring:Update(dt)
		if shake > 0.001 then
			local t = os.clock() * 34
			local offset = Vector3.new(
				math.noise(t, 0) * shake,
				math.noise(0, t) * shake,
				0
			)
			camera.CFrame = camera.CFrame * CFrame.new(offset * 0.35) * CFrame.Angles(math.rad(offset.Y * 0.8), math.rad(offset.X * 0.8), 0)
		end
		local fovDelta = fovSpring:Update(dt)
		camera.FieldOfView = baseFOV + fovDelta
	end)
end

function CameraController.Impulse(power)
	if shakeSpring then
		shakeSpring:Impulse(power)
	end
end

function CameraController.KickFOV(delta)
	if fovSpring then
		fovSpring:Impulse(delta)
	end
end

function CameraController.SetBlur(size, fadeTime)
	local blurEffect = ensureBlur()
	TweenService:Create(blurEffect, TweenInfo.new(fadeTime or 0.3, Enum.EasingStyle.Quad), { Size = size }):Play()
end

function CameraController.SetBaseFOV(fov)
	baseFOV = fov
end

return CameraController
]===])
make("ModuleScript", "VFXController", clientScript, [===[
--[[
	VFXController.lua
	Client-side effects renderer. Everything is generated procedurally at
	runtime (no uploaded assets needed): shockwave rings, slash arcs,
	ground craters, beams, hitsparks, afterimages, and the full
	world-ending ultimate cinematic.
]]

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local shared = ReplicatedStorage:WaitForChild("UBShared")
local GameConfig = require(shared.GameConfig)
local Remotes = require(shared.Remotes)

local VFXController = {}

local vfxRemote
local ui, camera

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARKS = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

local player = Players.LocalPlayer

local rng = Random.new()

--------------------------------------------------------------------
-- Primitives
--------------------------------------------------------------------

local function basePart(props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = Color3.new(1, 1, 1)
	for key, value in pairs(props or {}) do
		part[key] = value
	end
	part.Parent = workspace
	return part
end

local function playSound(soundName, position, volume, speed)
	local asset = GameConfig.Sounds[soundName]
	if not asset then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = asset
	sound.Volume = volume or 0.6
	sound.PlaybackSpeed = speed or (0.95 + rng:NextNumber() * 0.1)

	if position then
		local holder = basePart({ Size = Vector3.one, Transparency = 1, CFrame = CFrame.new(position) })
		sound.Parent = holder
		sound:Play()
		Debris:AddItem(holder, 6)
	else
		sound.Parent = game:GetService("SoundService")
		sound:Play()
		Debris:AddItem(sound, 6)
	end
end

local function shockwaveRing(position, startSize, endSize, color, duration, thickness)
	local ring = basePart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(thickness or 0.7, startSize, startSize),
		CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Transparency = 0.15,
	})
	TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = Vector3.new(thickness or 0.7, endSize, endSize),
		Transparency = 1,
		CFrame = CFrame.new(position + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
	}):Play()
	Debris:AddItem(ring, duration + 0.5)
	return ring
end

local function particleBurst(position, texture, count, color, speed, lifetime, size)
	local holder = basePart({ Size = Vector3.one, Transparency = 1, CFrame = CFrame.new(position) })
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 0.9
	emitter.Lifetime = NumberRange.new(lifetime * 0.5, lifetime)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size),
		NumberSequenceKeypoint.new(1, size * 0.2),
	})
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 3
	emitter.Acceleration = Vector3.new(0, -18, 0)
	emitter.Enabled = false
	emitter.Parent = holder
	emitter:Emit(count)
	Debris:AddItem(holder, lifetime + 1)
	return emitter
end

local function flashLight(position, color, brightness, range, duration)
	local holder = basePart({ Size = Vector3.one, Transparency = 1, CFrame = CFrame.new(position) })
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Parent = holder
	TweenService:Create(light, TweenInfo.new(duration, Enum.EasingStyle.Quad), { Brightness = 0 }):Play()
	Debris:AddItem(holder, duration + 0.2)
end

--------------------------------------------------------------------
-- Public effect builders
--------------------------------------------------------------------

function VFXController.SpawnShockwave(position, size, color, heavy)
	shockwaveRing(position, size * 0.15, size, color, heavy and 0.9 or 0.55, heavy and 1.2 or 0.6)
	task.delay(heavy and 0.12 or 0.06, function()
		shockwaveRing(position, size * 0.05, size * 0.65, Color3.new(1, 1, 1), 0.4, 0.35)
	end)
	particleBurst(position + Vector3.new(0, 1, 0), SMOKE, heavy and 26 or 12, color:Lerp(Color3.new(0, 0, 0), 0.4), heavy and 42 or 24, 1.1, heavy and 4 or 2.4)
	particleBurst(position + Vector3.new(0, 1, 0), SPARKS, heavy and 18 or 8, color, heavy and 60 or 36, 0.7, 1.6)
	flashLight(position, color, heavy and 6 or 3, heavy and 48 or 26, heavy and 0.7 or 0.4)

	local distanceToPlayer = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if distanceToPlayer then
		local dist = (distanceToPlayer.Position - position).Magnitude
		if dist < 90 then
			camera.Impulse((heavy and 2.4 or 1.1) * (1 - dist / 90))
		end
	end
	if heavy then
		playSound("Explosion", position, 0.7, 1)
	end
end

function VFXController.SpawnSlash(cf, size, color)
	local blade = basePart({
		Size = Vector3.new(size.X, size.Y, size.Z),
		CFrame = cf,
		Color = color,
		Transparency = 0.1,
	})
	local a0 = Instance.new("Attachment")
	a0.CFrame = CFrame.new(-size.X / 2, 0, 0)
	a0.Parent = blade
	local a1 = Instance.new("Attachment")
	a1.CFrame = CFrame.new(size.X / 2, 0, 0)
	a1.Parent = blade
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.LightEmission = 1
	trail.Lifetime = 0.18
	trail.Parent = blade

	TweenService:Create(blade, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Transparency = 1,
		Size = Vector3.new(size.X * 1.5, 0.05, size.Z * 1.5),
		CFrame = cf * CFrame.Angles(0, 0, math.rad(25)),
	}):Play()
	Debris:AddItem(blade, 0.6)
end

function VFXController.SpawnCrater(position, radius, color)
	local floorY = position.Y - 0.4
	local disc = basePart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, radius * 2, radius * 2),
		CFrame = CFrame.new(position.X, floorY, position.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(20, 10, 10),
		Material = Enum.Material.Slate,
		Transparency = 0,
	})
	TweenService:Create(disc, TweenInfo.new(4, Enum.EasingStyle.Quad), { Transparency = 1 }):Play()
	Debris:AddItem(disc, 4.5)

	for i = 1, 10 do
		local angle = (i / 10) * math.pi * 2 + rng:NextNumber() * 0.5
		local wedge = basePart({
			Size = Vector3.new(radius * 0.55, rng:NextNumber() * 1.6 + 0.6, radius * 0.28),
			CFrame = CFrame.new(position + Vector3.new(math.cos(angle) * radius * 0.55, 0.2, math.sin(angle) * radius * 0.55))
				* CFrame.Angles(0, -angle, math.rad(rng:NextNumber() * 14)),
			Color = Color3.fromRGB(15, 8, 8),
			Material = Enum.Material.Slate,
		})
		TweenService:Create(wedge, TweenInfo.new(3.5), { Transparency = 1 }):Play()
		Debris:AddItem(wedge, 4)
	end

	particleBurst(position + Vector3.new(0, 2, 0), SMOKE, 40, Color3.fromRGB(120, 90, 80), 55, 1.6, 5)
	particleBurst(position + Vector3.new(0, 1, 0), FIRE, 22, color, 35, 1.2, 3.2)
	flashLight(position, color, 8, radius * 3, 0.9)
	playSound("Explosion", position, 0.9, 0.85)
end

function VFXController.SpawnBeam(startPos, endPos, color, radius)
	local length = (endPos - startPos).Magnitude
	local mid = (startPos + endPos) / 2
	local beamCF = CFrame.lookAt(mid, endPos) * CFrame.Angles(0, 0, math.rad(90))

	local core = basePart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(length, radius, radius),
		CFrame = beamCF,
		Color = Color3.new(1, 1, 1),
	})
	local glow = basePart({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(length, radius * 2.6, radius * 2.6),
		CFrame = beamCF,
		Color = color,
		Transparency = 0.35,
	})
	flashLight(endPos, color, 10, 40, 0.6)
	particleBurst(endPos, SPARKS, 30, color, 50, 0.8, 2)

	TweenService:Create(core, TweenInfo.new(0.45, Enum.EasingStyle.Quart), { Size = Vector3.new(length, 0.1, 0.1), Transparency = 1 }):Play()
	TweenService:Create(glow, TweenInfo.new(0.45, Enum.EasingStyle.Quart), { Size = Vector3.new(length, 0.3, 0.3), Transparency = 1 }):Play()
	Debris:AddItem(core, 0.8)
	Debris:AddItem(glow, 0.8)
	playSound("Heavy", endPos, 0.8, 0.8)
end

function VFXController.SpawnHitSpark(position, crit)
	particleBurst(position, SPARKS, crit and 20 or 10, GameConfig.Colors.Hit, crit and 40 or 24, 0.5, crit and 1.8 or 1.1)
	flashLight(position, GameConfig.Colors.Hit, crit and 5 or 2.5, crit and 22 or 14, 0.25)
	playSound("Hit", position, 0.5, crit and 0.85 or 1.1)
end

function VFXController.SpawnAfterimage(character, color)
	local ok, clone = pcall(function()
		character.Archivable = true
		return character:Clone()
	end)
	if not ok or not clone then
		return
	end
	for _, obj in ipairs(clone:GetDescendants()) do
		if obj:IsA("BasePart") then
			obj.Color = color or GameConfig.Colors.Secondary
			obj.Material = Enum.Material.Neon
			obj.Transparency = 0.4
			obj.Anchored = true
			obj.CanCollide = false
		elseif not obj:IsA("BasePart") and not obj:IsA("Model") then
			obj:Destroy()
		end
	end
	local humanoid = clone:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:Destroy()
	end
	clone.Parent = workspace
	for _, part in ipairs(clone:GetDescendants()) do
		if part:IsA("BasePart") then
			TweenService:Create(part, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { Transparency = 1 }):Play()
		end
	end
	Debris:AddItem(clone, 0.6)
end

--------------------------------------------------------------------
-- Ultimate cinematics
--------------------------------------------------------------------

local function ultimateCharge(payload)
	local position = payload.Position
	local duration = payload.Duration or 2.4

	playSound("UltimateRoar", position, 1, 1)
	camera.SetBlur(14, duration * 0.6)
	camera.SetBaseFOV(78)

	local holder = basePart({ Size = Vector3.one, Transparency = 1, CFrame = CFrame.new(position) })
	local light = Instance.new("PointLight")
	light.Color = GameConfig.Colors.Ultimate
	light.Brightness = 0
	light.Range = 120
	light.Parent = holder
	TweenService:Create(light, TweenInfo.new(duration, Enum.EasingStyle.Quad), { Brightness = 15 }):Play()
	Debris:AddItem(holder, duration + 1)

	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = FIRE
	emitter.Color = ColorSequence.new(GameConfig.Colors.Ultimate, GameConfig.Colors.Primary)
	emitter.LightEmission = 1
	emitter.Lifetime = NumberRange.new(0.8, 1.6)
	emitter.Speed = NumberRange.new(10, 26)
	emitter.Size = NumberSequence.new(4, 0.5)
	emitter.Rate = 90
	emitter.Parent = holder
	task.delay(duration, function()
		emitter.Enabled = false
	end)

	for t = 0, duration, 0.35 do
		task.delay(t, function()
			shockwaveRing(position, 30 - t * 8, 6, GameConfig.Colors.Primary, 0.5, 0.5)
			camera.Impulse(0.5 + t * 0.9)
		end)
	end
end

local function ultimateBlast(payload)
	local position = payload.Position
	local radius = payload.Radius or 260

	camera.SetBaseFOV(70)
	camera.SetBlur(0, 0.2)
	camera.Impulse(12)
	playSound("Explosion", position, 1, 0.6)
	playSound("Explosion", position, 1, 0.9)

	if ui then
		ui.WhiteFlash()
	end

	local dome = basePart({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 10,
		CFrame = CFrame.new(position),
		Color = Color3.new(1, 1, 1),
		Transparency = 0.05,
	})
	TweenService:Create(dome, TweenInfo.new(1.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = Vector3.one * radius * 1.4,
		Transparency = 1,
	}):Play()
	Debris:AddItem(dome, 2.2)

	for i = 1, 6 do
		task.delay(i * 0.18, function()
			shockwaveRing(position, radius * 0.05, radius * (0.6 + i * 0.12), i % 2 == 0 and Color3.new(1, 1, 1) or GameConfig.Colors.Ultimate, 1.2, 1.5)
		end)
	end

	for i = 1, 10 do
		task.delay(0.2 + i * 0.14, function()
			local angle = rng:NextNumber() * math.pi * 2
			local dist = radius * (0.25 + rng:NextNumber() * 0.7)
			local landing = position + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
			local ground = workspace:Raycast(landing + Vector3.new(0, 120, 0), Vector3.new(0, -300, 0))
			local impact = ground and ground.Position or landing
			VFXController.SpawnShockwave(impact, 45, GameConfig.Colors.Primary, true)
			VFXController.SpawnCrater(impact, 9, GameConfig.Colors.Ultimate)
		end)
	end

	flashLight(position, Color3.new(1, 1, 1), 20, radius, 2)
	camera.SetBlur(0, 3)
end

--------------------------------------------------------------------
-- Remote binding
--------------------------------------------------------------------

local RENDERERS

local function onVFX(kind, payload)
	local renderer = RENDERERS[kind]
	if renderer and payload then
		renderer(payload)
	end
end

local function watchBlockingHighlights(character)
	local highlight = Instance.new("Highlight")
	highlight.FillColor = Color3.fromRGB(90, 160, 255)
	highlight.FillTransparency = 0.75
	highlight.OutlineColor = Color3.fromRGB(140, 200, 255)
	highlight.Enabled = false
	highlight.Parent = character
	local function apply()
		highlight.Enabled = character:GetAttribute("Blocking") == true
	end
	character:GetAttributeChangedSignal("Blocking"):Connect(apply)
	apply()
end

function VFXController.Init(deps)
	ui = deps.UI
	camera = deps.Camera

	RENDERERS = {
		Shockwave = function(p) VFXController.SpawnShockwave(p.Position, p.Size or 20, p.Color or GameConfig.Colors.Shockwave, p.Size and p.Size > 30) end,
		Slash = function(p) VFXController.SpawnSlash(p.CFrame, p.Size or Vector3.new(10, 1, 10), p.Color or GameConfig.Colors.Primary) end,
		Crater = function(p) VFXController.SpawnCrater(p.Position, p.Radius or 12, p.Color or GameConfig.Colors.Ultimate) end,
		Beam = function(p) VFXController.SpawnBeam(p.Start, p.Finish, p.Color or GameConfig.Colors.Beam, p.Radius or 2) end,
		HitSpark = function(p) VFXController.SpawnHitSpark(p.Position, p.Crit) end,
		GuardBreak = function(p)
			if p.Position then
				shockwaveRing(p.Position, 2, 16, Color3.fromRGB(140, 200, 255), 0.5, 0.5)
				particleBurst(p.Position, SPARKS, 26, Color3.fromRGB(160, 220, 255), 50, 0.8, 1.8)
				playSound("Hit", p.Position, 1, 0.7)
			end
		end,
		Death = function(p)
			particleBurst(p.Position, SMOKE, 20, Color3.fromRGB(200, 60, 60), 30, 1.2, 3)
		end,
		UltimateCharge = ultimateCharge,
		UltimateBlast = ultimateBlast,
	}

	vfxRemote = Remotes.Get("VFX")
	vfxRemote.OnClientEvent:Connect(onVFX)

	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other.Character then
			watchBlockingHighlights(other.Character)
		end
		other.CharacterAdded:Connect(watchBlockingHighlights)
	end
end

function VFXController.PlaySound(soundName, position, volume, speed)
	playSound(soundName, position, volume, speed)
end

function VFXController.GetRNG()
	return rng
end

return VFXController
]===])
make("ModuleScript", "StateController", clientScript, [===[
--[[
	StateController.lua
	Listens to the StateUpdate remote and routes server truth to the right
	subsystem: meter -> UI, combo -> UI, knockback -> own character physics,
	barrage -> combat controller, damage numbers -> UI + camera impulse.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("UBShared")
local Remotes = require(shared.Remotes)

local StateController = {}

local player = Players.LocalPlayer

local meter = 0
local barrageRunner = nil

function StateController.GetMeter()
	return meter
end

function StateController.SetBarrageRunner(fn)
	barrageRunner = fn
end

function StateController.Init(deps)
	local stateUpdate = Remotes.Get("StateUpdate")

	stateUpdate.OnClientEvent:Connect(function(payload)
		if typeof(payload) ~= "table" or type(payload.Type) ~= "string" then
			return
		end

		if payload.Type == "Meter" then
			meter = payload.Value or 0
			deps.UI.SetMeter(meter)
		elseif payload.Type == "Combo" then
			deps.UI.ShowCombo(payload.Count or 0)
		elseif payload.Type == "DamageDealt" then
			deps.UI.SpawnDamageNumber(payload.Position, payload.Amount or 0, payload.Crit, payload.Blocked)
			if not payload.Blocked then
				deps.Camera.Impulse(payload.Crit and 1.6 or 0.7)
			end
		elseif payload.Type == "Knockback" then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and typeof(payload.Velocity) == "Vector3" then
				root.AssemblyLinearVelocity = payload.Velocity
			end
		elseif payload.Type == "Cooldown" then
			deps.UI.SetCooldown(payload.Move, payload.Duration or 0)
		elseif payload.Type == "Leap" then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and typeof(payload.Power) == "number" then
				local look = root.CFrame.LookVector
				local forward = typeof(payload.Forward) == "number" and payload.Forward or 0
				root.AssemblyLinearVelocity = Vector3.new(look.X * forward, payload.Power, look.Z * forward)
			end
		elseif payload.Type == "Barrage" then
			if barrageRunner then
				task.spawn(barrageRunner, payload.Target, payload.Ticks, payload.Interval)
			end
		end
	end)

	local function watchCharacter(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if not humanoid then
			return
		end
		deps.UI.SetHealth(humanoid.Health / humanoid.MaxHealth)
		humanoid.HealthChanged:Connect(function(health)
			deps.UI.SetHealth(health / humanoid.MaxHealth)
			if health < humanoid.MaxHealth then
				deps.UI.FlashHurt()
			end
		end)
	end

	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

return StateController
]===])
make("ModuleScript", "RagdollController", clientScript, [===[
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
]===])
make("ModuleScript", "UIController", clientScript, [===[
--[[
	UIController.lua
	Fully programmatic, animated HUD. No manual UI building in Studio needed.
	Design language: dark glass panels, soft strokes, gradient fills,
	spring-driven motion. Includes health bar with damage ghost, ultimate
	meter with ready-pulse, ability bar with cooldown sweeps, combo counter,
	floating damage numbers, hurt vignette and ultimate white flash.
]]

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local shared = ReplicatedStorage:WaitForChild("UBShared")
local GameConfig = require(shared.GameConfig)
local Moves = require(shared.Moves)
local Spring = require(shared.Spring)

local UIController = {}

local player = Players.LocalPlayer

local gui
local screenScale

local healthFill, healthGhost, healthLabel
local healthSpring
local meterFill, meterLabel, meterStroke
local abilitySlots = {}
local comboNumber, comboSuffix
local comboScale
local hurtVignette, whiteFlash
local denyLabel
local comboToken = 0
local meterPulseToken = 0
local comboHolder
local healthSpringLoop

local C = GameConfig.Colors

--------------------------------------------------------------------
-- Builder helpers
--------------------------------------------------------------------

local function corner(instance, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = instance
	return c
end

local function stroke(instance, thickness, transparency, color)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0.5
	s.Color = color or Color3.new(1, 1, 1)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = instance
	return s
end

local function gradient(instance, colorA, colorB, rotation)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(colorA, colorB)
	g.Rotation = rotation or 90
	g.Parent = instance
	return g
end

local function label(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = false
	l.TextSize = 14
	l.TextXAlignment = Enum.TextXAlignment.Center
	for key, value in pairs(props or {}) do
		l[key] = value
	end
	l.Parent = parent
	return l
end

--------------------------------------------------------------------
-- Build
--------------------------------------------------------------------

local function buildHealthBar(parent)
	local holder = Instance.new("Frame")
	holder.Name = "HealthPanel"
	holder.AnchorPoint = Vector2.new(0, 1)
	holder.Position = UDim2.new(0.025, 0, 0.965, 0)
	holder.Size = UDim2.new(0.3, 0, 0, 30)
	holder.BackgroundColor3 = C.UIBackground
	holder.BackgroundTransparency = 0.25
	holder.Parent = parent
	corner(holder, 10)
	stroke(holder, 1.4, 0.75)

	healthGhost = Instance.new("Frame")
	healthGhost.Name = "Ghost"
	healthGhost.AnchorPoint = Vector2.new(0, 0)
	healthGhost.Position = UDim2.new(0, 0, 0, 0)
	healthGhost.Size = UDim2.new(1, 0, 1, 0)
	healthGhost.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	healthGhost.BackgroundTransparency = 0.55
	healthGhost.BorderSizePixel = 0
	healthGhost.Parent = holder
	corner(healthGhost, 10)

	healthFill = Instance.new("Frame")
	healthFill.Name = "Fill"
	healthFill.Size = UDim2.new(1, 0, 1, 0)
	healthFill.BackgroundColor3 = C.Health
	healthFill.BorderSizePixel = 0
	healthFill.Parent = holder
	corner(healthFill, 10)
	gradient(healthFill, Color3.fromRGB(140, 255, 170), Color3.fromRGB(60, 200, 100))

	healthLabel = label(holder, {
		Size = UDim2.new(1, 0, 1, 0),
		Text = "100",
		TextSize = 16,
		Font = Enum.Font.GothamBlack,
	})
	stroke(healthLabel, 1, 0.4, Color3.fromRGB(0, 0, 0))

	healthSpring = Spring.new(3, 0.7, 1)
end

local function buildMeter(parent)
	local holder = Instance.new("Frame")
	holder.Name = "UltimatePanel"
	holder.AnchorPoint = Vector2.new(1, 1)
	holder.Position = UDim2.new(0.975, 0, 0.965, 0)
	holder.Size = UDim2.new(0.3, 0, 0, 30)
	holder.BackgroundColor3 = C.UIBackground
	holder.BackgroundTransparency = 0.25
	holder.Parent = parent
	corner(holder, 10)
	meterStroke = stroke(holder, 1.4, 0.75, C.Ultimate)

	meterFill = Instance.new("Frame")
	meterFill.Name = "Fill"
	meterFill.Size = UDim2.new(0, 0, 1, 0)
	meterFill.BackgroundColor3 = C.Ultimate
	meterFill.BorderSizePixel = 0
	meterFill.Parent = holder
	corner(meterFill, 10)
	gradient(meterFill, Color3.fromRGB(255, 200, 90), Color3.fromRGB(255, 110, 30))

	meterLabel = label(holder, {
		Size = UDim2.new(1, 0, 1, 0),
		Text = "ULTIMATE 0%",
		TextSize = 15,
		Font = Enum.Font.GothamBlack,
	})
	stroke(meterLabel, 1, 0.4, Color3.fromRGB(0, 0, 0))

	denyLabel = label(gui, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(0.975, 0, 0.905, 0),
		Size = UDim2.new(0.3, 0, 0, 18),
		Text = "NOT READY - HIT DUMMIES OR PLAYERS TO CHARGE!",
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		TextColor3 = C.HealthLow,
		Visible = false,
	})
	stroke(denyLabel, 1, 0.5, Color3.fromRGB(0, 0, 0))
end

local function buildAbilityBar(parent)
	local bar = Instance.new("Frame")
	bar.Name = "AbilityBar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 0.97, 0)
	bar.Size = UDim2.new(0, 4 * 72 + 3 * 12, 0, 72)
	bar.BackgroundTransparency = 1
	bar.Parent = parent

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 12)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = bar

	for _, moveId in ipairs(Moves.Order) do
		local move = Moves[moveId]

		local slot = Instance.new("Frame")
		slot.Name = moveId
		slot.Size = UDim2.fromOffset(72, 72)
		slot.BackgroundColor3 = C.UIBackground
		slot.BackgroundTransparency = 0.25
		slot.Parent = bar
		corner(slot, 14)
		stroke(slot, 1.4, 0.7, move.Color)

		local icon = label(slot, {
			Size = UDim2.new(1, 0, 1, -18),
			Position = UDim2.fromOffset(0, 4),
			Text = move.Name:sub(1, 1),
			TextSize = 30,
			Font = Enum.Font.GothamBlack,
			TextColor3 = move.Color,
		})
		stroke(icon, 1, 0.5, Color3.fromRGB(0, 0, 0))

		label(slot, {
			Size = UDim2.new(1, -6, 0, 14),
			Position = UDim2.new(0, 3, 1, -17),
			Text = move.Name:upper(),
			TextSize = 9,
			TextColor3 = Color3.fromRGB(200, 200, 210),
		})

		local keyBadge = Instance.new("Frame")
		keyBadge.Size = UDim2.fromOffset(18, 18)
		keyBadge.AnchorPoint = Vector2.new(1, 0)
		keyBadge.Position = UDim2.new(1, -4, 0, 4)
		keyBadge.BackgroundColor3 = move.Color
		keyBadge.BorderSizePixel = 0
		keyBadge.Parent = slot
		corner(keyBadge, 6)
		local keyNames = {
			[Enum.KeyCode.One] = "1",
			[Enum.KeyCode.Two] = "2",
			[Enum.KeyCode.Three] = "3",
			[Enum.KeyCode.Four] = "4",
		}
		label(keyBadge, {
			Size = UDim2.new(1, 0, 1, 0),
			Text = keyNames[move.Key] or move.Key.Name:sub(1, 1),
			TextSize = 11,
			Font = Enum.Font.GothamBlack,
			TextColor3 = Color3.fromRGB(10, 10, 14),
		})

		local overlay = Instance.new("Frame")
		overlay.Name = "Cooldown"
		overlay.AnchorPoint = Vector2.new(0, 0)
		overlay.Position = UDim2.new(0, 0, 0, 0)
		overlay.Size = UDim2.new(1, 0, 0, 0)
		overlay.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
		overlay.BackgroundTransparency = 0.35
		overlay.BorderSizePixel = 0
		overlay.Visible = false
		overlay.Parent = slot
		corner(overlay, 14)

		local cooldownText = label(slot, {
			Size = UDim2.new(1, 0, 1, 0),
			Text = "",
			TextSize = 22,
			Font = Enum.Font.GothamBlack,
			Visible = false,
		})
		stroke(cooldownText, 1, 0.3, Color3.fromRGB(0, 0, 0))

		abilitySlots[moveId] = { Overlay = overlay, Text = cooldownText, Slot = slot }
	end
end

local function buildComboCounter(parent)
	local holder = Instance.new("Frame")
	holder.Name = "Combo"
	holder.AnchorPoint = Vector2.new(1, 0)
	holder.Position = UDim2.new(0.975, 0, 0.28, 0)
	holder.Size = UDim2.new(0, 220, 0, 90)
	holder.BackgroundTransparency = 1
	holder.Visible = false
	holder.Parent = parent

	comboScale = Instance.new("UIScale")
	comboScale.Parent = holder

	comboNumber = label(holder, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0, 130, 1, 0),
		Text = "0",
		TextSize = 64,
		TextXAlignment = Enum.TextXAlignment.Right,
		Font = Enum.Font.GothamBlack,
		TextColor3 = Color3.new(1, 1, 1),
	})
	comboHolder = holder
	stroke(comboNumber, 2, 0.2, C.Primary)

	comboSuffix = label(holder, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -6),
		Size = UDim2.new(0, 120, 0, 26),
		Text = "HITS",
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Right,
		Font = Enum.Font.GothamBlack,
		TextColor3 = C.Primary,
	})
	stroke(comboSuffix, 1, 0.4, Color3.fromRGB(0, 0, 0))
end

local function buildOverlays(parent)
	hurtVignette = Instance.new("Frame")
	hurtVignette.Name = "HurtVignette"
	hurtVignette.Size = UDim2.fromScale(1, 1)
	hurtVignette.BackgroundColor3 = C.HealthLow
	hurtVignette.BackgroundTransparency = 1
	hurtVignette.BorderSizePixel = 0
	hurtVignette.Parent = parent
	local vignetteGradient = Instance.new("UIGradient")
	vignetteGradient.Rotation = 90
	vignetteGradient.Color = ColorSequence.new(C.HealthLow, C.HealthLow)
	vignetteGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.45, 0.9),
		NumberSequenceKeypoint.new(0.55, 0.9),
		NumberSequenceKeypoint.new(1, 0.1),
	})
	vignetteGradient.Parent = hurtVignette

	whiteFlash = Instance.new("Frame")
	whiteFlash.Name = "WhiteFlash"
	whiteFlash.Size = UDim2.fromScale(1, 1)
	whiteFlash.BackgroundColor3 = Color3.new(1, 1, 1)
	whiteFlash.BackgroundTransparency = 1
	whiteFlash.BorderSizePixel = 0
	whiteFlash.ZIndex = 50
	whiteFlash.Parent = parent

	local title = label(parent, {
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(0.025, 0, 0.03, 0),
		Size = UDim2.new(0, 320, 0, 22),
		Text = "ULTIMATE BATTLEGROUNDS",
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.GothamBlack,
		TextColor3 = Color3.fromRGB(230, 230, 240),
		BackgroundTransparency = 1,
	})
	stroke(title, 1, 0.6, Color3.fromRGB(0, 0, 0))
end

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "UltimateBattlegroundsHUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	screenScale = Instance.new("UIScale")
	screenScale.Parent = gui
	local function updateScale()
		local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
		if viewport then
			screenScale.Scale = math.clamp(viewport.X / 1280, 0.75, 1.4)
		end
	end
	updateScale()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(updateScale)

	buildOverlays(gui)
	buildHealthBar(gui)
	buildMeter(gui)
	buildAbilityBar(gui)
	buildComboCounter(gui)

	gui.Parent = player:WaitForChild("PlayerGui")

	healthSpringLoop()
end

--------------------------------------------------------------------
-- Runtime animation loops
--------------------------------------------------------------------

local RunService = game:GetService("RunService")

local function healthSpringLoopImpl()
	RunService.RenderStepped:Connect(function(dt)
		if healthSpring then
			local value = healthSpring:Update(dt)
			if healthGhost then
				healthGhost.Size = UDim2.new(math.clamp(value, 0, 1), 0, 1, 0)
			end
		end
	end)
end
healthSpringLoop = healthSpringLoopImpl

local function pulseMeter()
	meterPulseToken += 1
	local token = meterPulseToken
	task.spawn(function()
		while token == meterPulseToken do
			TweenService:Create(meterStroke, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				Transparency = 0,
				Thickness = 2.4,
			}):Play()
			TweenService:Create(meterFill, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				BackgroundColor3 = Color3.fromRGB(255, 230, 150),
			}):Play()
			task.wait(0.55)
			TweenService:Create(meterStroke, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				Transparency = 0.15,
				Thickness = 1.6,
			}):Play()
			TweenService:Create(meterFill, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				BackgroundColor3 = C.Ultimate,
			}):Play()
			task.wait(0.55)
		end
	end)
end

--------------------------------------------------------------------
-- Public API
--------------------------------------------------------------------

function UIController.SetHealth(pct)
	pct = math.clamp(pct, 0, 1)
	TweenService:Create(healthFill, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {
		Size = UDim2.new(pct, 0, 1, 0),
		BackgroundColor3 = C.Health:Lerp(C.HealthLow, math.clamp(1 - pct * 2.2, 0, 1)),
	}):Play()
	healthSpring.Target = pct
	healthLabel.Text = tostring(math.ceil(pct * 100))
end

function UIController.SetMeter(value)
	local pct = math.clamp(value / GameConfig.Meter.Max, 0, 1)
	TweenService:Create(meterFill, TweenInfo.new(0.3, Enum.EasingStyle.Quart), {
		Size = UDim2.new(pct, 0, 1, 0),
	}):Play()
	if pct >= 1 then
		meterLabel.Text = "WORLD SHATTER READY  [G]"
		pulseMeter()
	else
		meterLabel.Text = ("ULTIMATE %d%%"):format(math.floor(pct * 100))
		meterPulseToken += 1
		meterStroke.Thickness = 1.4
		meterStroke.Transparency = 0.75
	end
end

function UIController.SetCooldown(moveId, duration)
	local slot = abilitySlots[moveId]
	if not slot then
		return
	end
	local overlay, text = slot.Overlay, slot.Text
	overlay.Visible = true
	text.Visible = true
	slot.Slot.BackgroundTransparency = 0.5

	task.spawn(function()
		local start = os.clock()
		while true do
			local elapsed = os.clock() - start
			local remaining = duration - elapsed
			if remaining <= 0 then
				break
			end
			local frac = remaining / duration
			overlay.Size = UDim2.new(1, 0, frac, 0)
			text.Text = remaining >= 1 and tostring(math.floor(remaining + 0.5)) or ("%.1f"):format(remaining)
			task.wait(0.05)
		end
		overlay.Visible = false
		text.Visible = false
		slot.Slot.BackgroundTransparency = 0.25
		slot.Slot.Size = UDim2.fromOffset(72, 72)
	end)
end

function UIController.ShowCombo(count)
	if count <= 0 then
		return
	end
	comboToken += 1
	local token = comboToken
	comboNumber.Text = tostring(count)
	comboSuffix.Text = count == 1 and "HIT" or "HITS"
	comboNumber.TextColor3 = count >= 10 and C.Ultimate or Color3.new(1, 1, 1)
	comboScale.Scale = 1.4
	comboHolder.Visible = true

	TweenService:Create(comboScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()

	task.delay(2.2, function()
		if token ~= comboToken then
			return
		end
		comboHolder.Visible = false
	end)
end

function UIController.SpawnDamageNumber(position, amount, crit, blocked)
	if typeof(position) ~= "Vector3" then
		return
	end
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.one
	holder.CFrame = CFrame.new(position + Vector3.new((math.random() - 0.5) * 2.5, 2.5, (math.random() - 0.5) * 2.5))
	holder.Parent = workspace

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(120, 50)
	billboard.AlwaysOnTop = true
	billboard.Parent = holder

	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.GothamBlack
	text.Text = blocked and ("BLOCK " .. amount) or tostring(amount)
	text.TextSize = crit and 34 or 24
	text.TextColor3 = blocked and Color3.fromRGB(150, 190, 255) or (crit and C.Crit or C.Hit)
	text.TextStrokeTransparency = 0.2
	text.Parent = billboard

	TweenService:Create(holder, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = holder.CFrame + Vector3.new(0, crit and 4.5 or 3, 0),
	}):Play()
	TweenService:Create(text, TweenInfo.new(0.7, Enum.EasingStyle.Quad), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(holder, 1)
end

function UIController.FlashHurt()
	TweenService:Create(hurtVignette, TweenInfo.new(0.08), { BackgroundTransparency = 0.55 }):Play()
	task.delay(0.1, function()
		TweenService:Create(hurtVignette, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	end)
end

function UIController.WhiteFlash()
	whiteFlash.BackgroundTransparency = 0.05
	TweenService:Create(whiteFlash, TweenInfo.new(1.2, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
end

function UIController.DenyUltimate()
	TweenService:Create(meterFill, TweenInfo.new(0.1), { BackgroundColor3 = C.HealthLow }):Play()
	task.delay(0.12, function()
		TweenService:Create(meterFill, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { BackgroundColor3 = C.Ultimate }):Play()
	end)
	denyLabel.Visible = true
	denyLabel.TextTransparency = 0
	task.delay(1.8, function()
		TweenService:Create(denyLabel, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { TextTransparency = 1 }):Play()
	end)
end

function UIController.Init()
	build()
	UIController.SetMeter(0)
	UIController.SetHealth(1)
end

return UIController
]===])

print("========================================")
print("ULTIMATE BATTLEGROUNDS INSTALLED!")
print("All folders and scripts created. Press Play!")
print("========================================")
