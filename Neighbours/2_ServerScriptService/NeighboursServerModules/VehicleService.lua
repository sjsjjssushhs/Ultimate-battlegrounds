--!strict
-- NEIGHBOURS // VehicleService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Builds fully functional vehicles procedurally from VehicleDefinitions recipes:
-- real chassis physics (spring suspension, motor wheels, steering servos), a central
-- server drive loop, ownership locking, paint and spawn/despawn management.
-- No external models are used anywhere.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))
local VehicleDefinitions = require(Shared:WaitForChild("VehicleDefinitions"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))

local VehicleService = {}

local DataServiceModule: any = nil

local VehicleRemote: RemoteEvent
local VehicleStateRemote: RemoteEvent

type WheelAssembly = {
	Mount: BasePart,
	Suspension: BasePart,
	Knuckle: BasePart?,
	Wheel: BasePart,
	DriveMotor: HingeConstraint?,
	SteerServo: HingeConstraint?,
	IsFront: boolean,
}

type VehicleData = {
	Model: Model,
	Owner: Player,
	Def: any,
	Seat: VehicleSeat,
	Body: BasePart,
	Wheels: {WheelAssembly},
	CurrentSpeed: number,
	Headlights: {BasePart},
	BrakeLights: {BasePart},
	HeadlightsOn: boolean,
	EngineSound: Sound?,
	Unlocked: boolean,
	LastNetworkOwner: Player?,
	OccupantChanged: RBXScriptConnection?,
}

local activeVehicles: {[Model]: VehicleData} = {}
local playerVehicleCount: {[Player]: number} = {}

-- ================================================================ construction helpers

local function newPart(props: {[string]: any}, className: string?): BasePart
	local part = Instance.new(className or "Part") :: BasePart
	part.Anchored = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props) do
		(part :: any)[key] = value
	end
	return part
end

local function makeWheel(definition: any, position: CFrame, isFront: boolean, parent: Instance): WheelAssembly
	local radius = definition.WheelRadius
	local width = math.max(0.55, radius * 0.55)

	local mount = newPart({
		Name = "WheelMount",
		Size = Vector3.new(0.4, 0.4, 0.4),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CFrame = position,
		Parent = parent,
	})

	local suspension = newPart({
		Name = "Suspension",
		Size = Vector3.new(0.3, 0.3, 0.3),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CFrame = position,
		Parent = parent,
	})

	-- prismatic joint: suspension slides vertically on the mount.
	-- Attachments are co-located at rest (offset 0), travel: drop 0.35 / rise 0.15
	local attach0 = Instance.new("Attachment")
	attach0.Position = Vector3.zero
	attach0.Parent = mount
	local attach1 = Instance.new("Attachment")
	attach1.Position = Vector3.zero
	attach1.Parent = suspension

	local prismatic = Instance.new("PrismaticConstraint")
	prismatic.Attachment0 = attach0
	prismatic.Attachment1 = attach1
	prismatic.Axis = Vector3.yAxis
	prismatic.LimitsEnabled = true
	prismatic.LowerLimit = -0.35
	prismatic.UpperLimit = 0.15
	prismatic.Parent = mount

	local springAttach0 = Instance.new("Attachment")
	springAttach0.Position = Vector3.new(0, 0.3, 0)
	springAttach0.Parent = mount
	local springAttach1 = Instance.new("Attachment")
	springAttach1.Parent = suspension

	local spring = Instance.new("SpringConstraint")
	spring.Attachment0 = springAttach0
	spring.Attachment1 = springAttach1
	spring.FreeLength = 0.3
	spring.Stiffness = definition.SuspensionStiffness
	spring.Damping = definition.SuspensionStiffness / 8
	spring.MaxForce = 1e6
	spring.Parent = mount

	local knuckle: BasePart? = nil
	local steerServo: HingeConstraint? = nil
	local wheelHost = suspension

	if isFront then
		knuckle = newPart({
			Name = "Knuckle",
			Size = Vector3.new(0.25, 0.25, 0.25),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CFrame = position,
			Parent = parent,
		})
		local steer0 = Instance.new("Attachment")
		steer0.Axis = Vector3.yAxis
		steer0.Parent = suspension
		local steer1 = Instance.new("Attachment")
		steer1.Axis = Vector3.yAxis
		steer1.Parent = knuckle :: BasePart

		local servo = Instance.new("HingeConstraint")
		servo.Attachment0 = steer0
		servo.Attachment1 = steer1
		servo.ActuatorType = Enum.ActuatorType.Servo
		servo.ServoMaxTorque = 1e7
		servo.AngularSpeed = 10
		servo.TargetAngle = 0
		servo.Parent = suspension
		steerServo = servo
		wheelHost = knuckle :: BasePart
	end

	local wheel = newPart({
		Name = "Wheel",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(width, radius * 2, radius * 2),
		Color = Color3.fromRGB(20, 20, 20),
		Material = Enum.Material.SmoothPlastic,
		CFrame = position,
		CustomPhysicalProperties = PhysicalProperties.new(0.7, 1.6, 0.2, 1, 1),
		Parent = parent,
	})

	-- rim detail
	local rim = newPart({
		Name = "Rim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(width + 0.06, radius * 1.1, radius * 1.1),
		Color = Color3.fromRGB(190, 190, 200),
		Material = Enum.Material.Metal,
		CanCollide = false,
		CanQuery = false,
		Massless = true,
		CFrame = (wheel :: BasePart).CFrame,
		Parent = parent,
	})
	local rimWeld = Instance.new("WeldConstraint")
	rimWeld.Part0 = wheel :: BasePart
	rimWeld.Part1 = rim
	rimWeld.Parent = wheel

	local hinge0 = Instance.new("Attachment")
	hinge0.Axis = Vector3.xAxis
	hinge0.Parent = wheelHost
	local hinge1 = Instance.new("Attachment")
	hinge1.Axis = Vector3.xAxis
	hinge1.Parent = wheel :: BasePart

	local driveMotor: HingeConstraint? = nil
	if not isFront or definition.Style == "Supercar" then
		local motor = Instance.new("HingeConstraint")
		motor.Attachment0 = hinge0
		motor.Attachment1 = hinge1
		motor.ActuatorType = Enum.ActuatorType.Motor
		motor.MotorMaxTorque = 60000
		motor.AngularVelocity = 0
		motor.Parent = wheelHost
		driveMotor = motor
	else
		local freeSpin = Instance.new("HingeConstraint")
		freeSpin.Attachment0 = hinge0
		freeSpin.Attachment1 = hinge1
		freeSpin.ActuatorType = Enum.ActuatorType.None
		freeSpin.Parent = wheelHost
		driveMotor = nil
	end

	return {
		Mount = mount,
		Suspension = suspension,
		Knuckle = knuckle,
		Wheel = wheel :: BasePart,
		DriveMotor = driveMotor,
		SteerServo = steerServo,
		IsFront = isFront,
	}
end

-- ================================================================ visual body

local function buildBody(definition: any, model: Model, color: Color3): (BasePart, {BasePart}, {BasePart}, {BasePart})
	local paintable: {BasePart} = {}
	local headlights: {BasePart} = {}
	local brakeLights: {BasePart} = {}

	local length = definition.Length
	local width = definition.Width
	local height = definition.Height

	local bodyHeight = definition.Style == "SUV" and height * 0.5 or height * 0.42
	local body = newPart({
		Name = "Body",
		Size = Vector3.new(width, bodyHeight, length),
		Color = color,
		Material = Enum.Material.Metal,
		CanCollide = true,
		CustomPhysicalProperties = PhysicalProperties.new(0.5, 0.3, 0.3, 1, 1),
		Parent = model,
	})
	body:SetAttribute("Paintable", true)
	table.insert(paintable, body)

	local cabinLength = definition.Style == "SUV" and length * 0.55 or length * 0.38
	local cabinHeight = height - bodyHeight - 0.15
	local cabinZ = definition.Style == "Supercar" and length * 0.08 or length * 0.05
	local cabin = newPart({
		Name = "Cabin",
		Size = Vector3.new(width * 0.86, math.max(cabinHeight, 0.8), cabinLength),
		Color = color,
		Material = Enum.Material.Metal,
		CanCollide = true,
		CFrame = body.CFrame * CFrame.new(0, bodyHeight / 2 + math.max(cabinHeight, 0.8) / 2, cabinZ),
		CustomPhysicalProperties = PhysicalProperties.new(0.5, 0.3, 0.3, 1, 1),
		Parent = model,
	})
	cabin:SetAttribute("Paintable", true)
	table.insert(paintable, cabin)

	-- glass
	local glass = newPart({
		Name = "Windshield",
		Size = Vector3.new(width * 0.8, math.max(cabinHeight, 0.8) * 0.7, cabinLength * 0.92),
		Color = Color3.fromRGB(120, 170, 200),
		Material = Enum.Material.Glass,
		Transparency = 0.45,
		CanCollide = false,
		CanQuery = false,
		Massless = true,
		CFrame = cabin.CFrame * CFrame.new(0, 0.05, 0),
		Parent = model,
	})
	local glassWeld = Instance.new("WeldConstraint")
	glassWeld.Part0 = cabin
	glassWeld.Part1 = glass
	glassWeld.Parent = cabin

	-- hood wedge for supercars
	if definition.Style == "Supercar" then
		local hood = newPart({
			Name = "Hood",
			Size = Vector3.new(width * 0.94, bodyHeight * 0.75, length * 0.3),
			Color = color,
			Material = Enum.Material.Metal,
			CanCollide = true,
			CFrame = body.CFrame * CFrame.new(0, -bodyHeight * 0.1, -length * 0.42) * CFrame.Angles(math.rad(180), 0, 0),
			Parent = model,
		}, "WedgePart")
		hood:SetAttribute("Paintable", true)
		table.insert(paintable, hood)

		local spoiler = newPart({
			Name = "Spoiler",
			Size = Vector3.new(width * 0.9, 0.15, 0.6),
			Color = Color3.fromRGB(25, 25, 28),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Massless = true,
			CFrame = body.CFrame * CFrame.new(0, bodyHeight * 0.9, length * 0.48),
			Parent = model,
		})
		local spoilerWeld = Instance.new("WeldConstraint")
		spoilerWeld.Part0 = body
		spoilerWeld.Part1 = spoiler
		spoilerWeld.Parent = body
	end

	-- lights
	for side = -1, 1, 2 do
		local head = newPart({
			Name = "Headlight",
			Size = Vector3.new(width * 0.18, 0.22, 0.15),
			Color = Color3.fromRGB(255, 245, 200),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Massless = true,
			CFrame = body.CFrame * CFrame.new(side * width * 0.32, bodyHeight * 0.1, -length / 2 - 0.05),
			Parent = model,
		})
		local light = Instance.new("SpotLight")
		light.Angle = 60
		light.Brightness = 0
		light.Range = 45
		light.Face = Enum.NormalId.Front
		light.Parent = head
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = head
		weld.Parent = body
		table.insert(headlights, head)

		local brake = newPart({
			Name = "BrakeLight",
			Size = Vector3.new(width * 0.18, 0.22, 0.15),
			Color = Color3.fromRGB(120, 20, 20),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Massless = true,
			CFrame = body.CFrame * CFrame.new(side * width * 0.32, bodyHeight * 0.1, length / 2 + 0.05),
			Parent = model,
		})
		local brakeWeld = Instance.new("WeldConstraint")
		brakeWeld.Part0 = body
		brakeWeld.Part1 = brake
		brakeWeld.Parent = body
		table.insert(brakeLights, brake)
	end

	return body, paintable, headlights, brakeLights
end

-- ================================================================ spawning

function VehicleService.buildVisualModel(definition: any, color: Color3): Model
	-- static display model for the dealership (anchored, no physics)
	local model = Instance.new("Model")
	model.Name = definition.Name .. "Display"

	local body, paintable, headlights, brakeLights = buildBody(definition, model, color)
	body.Anchored = true
	body.CanCollide = false
	for _, part in ipairs(paintable) do
		part.Anchored = true
		part.CanCollide = false
	end
	model.PrimaryPart = body
	return model
end

function VehicleService.spawnVehicle(player: Player, vehicleId: string, spawnCFrame: CFrame): Model?
	local definition = VehicleDefinitions.get(vehicleId)
	if not definition then
		return nil
	end

	local model = Instance.new("Model")
	model.Name = definition.Name .. "_" .. player.Name

	local profile = DataServiceModule.getProfile(player)
	local color = definition.DefaultColor
	if profile and profile.VehicleColors[vehicleId] then
		local c = profile.VehicleColors[vehicleId]
		color = Color3.fromRGB(c[1], c[2], c[3])
	end

	local body, paintable, headlights, brakeLights = buildBody(definition, model, color)

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriverSeat"
	seat.Size = Vector3.new(1.6, 0.4, 1.6)
	seat.Color = Color3.fromRGB(30, 30, 34)
	seat.Material = Enum.Material.Fabric
	seat.MaxSpeed = 0 -- we drive via constraints, not the seat's built-in motor
	seat.Torque = 0
	seat.TurnSpeed = 0
	seat.HeadsUpDisplay = false
	seat.Disabled = false
	seat.Anchored = false
	seat.CanCollide = false
	seat.CFrame = body.CFrame * CFrame.new(-definition.Width * 0.12, 0.2, -definition.Length * 0.05)
	seat.Parent = model
	local seatWeld = Instance.new("WeldConstraint")
	seatWeld.Part0 = body
	seatWeld.Part1 = seat
	seatWeld.Parent = body

	-- wheels
	local wheels: {WheelAssembly} = {}
	local halfL = definition.Length / 2 - definition.WheelRadius * 0.9
	local halfW = definition.Width / 2 + 0.15
	local baseY = -definition.Height * 0.28
	for _, corner in ipairs({
		{ front = true, side = -1, z = -halfL },
		{ front = true, side = 1, z = -halfL },
		{ front = false, side = -1, z = halfL },
		{ front = false, side = 1, z = halfL },
	}) do
		local pos = body.CFrame * CFrame.new(corner.side * halfW, baseY, corner.z)
		local assembly = makeWheel(definition, pos, corner.front, model)
		local bodyWeld = Instance.new("WeldConstraint")
		bodyWeld.Part0 = body
		bodyWeld.Part1 = assembly.Mount
		bodyWeld.Parent = body
		table.insert(wheels, assembly)
	end

	model.PrimaryPart = body

	-- engine sound
	local engineSound = Instance.new("Sound")
	engineSound.Name = "Engine"
	engineSound.SoundId = SoundIds.EngineLoop
	engineSound.Looped = true
	engineSound.Volume = 0
	engineSound.RollOffMaxDistance = 120
	engineSound.Parent = body

	-- ownership + lock attributes
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("OwnerName", player.Name)
	model:SetAttribute("VehicleId", vehicleId)
	model:SetAttribute("Unlocked", not Config.Vehicles.LockDefault)
	model:SetAttribute("IsVehicle", true)

	-- flip prompt
	local flipPrompt = Instance.new("ProximityPrompt")
	flipPrompt.Name = "FlipPrompt"
	flipPrompt.ActionText = "Flip"
	flipPrompt.ObjectText = definition.Name
	flipPrompt.MaxActivationDistance = 12
	flipPrompt.Enabled = false
	flipPrompt.HoldDuration = 0.5
	flipPrompt.RequiresLineOfSight = false
	flipPrompt.Parent = body
	flipPrompt.Triggered:Connect(function(who)
		if who == player or model:GetAttribute("Unlocked") then
			local look = body.CFrame.LookVector
			local flatLook = Vector3.new(look.X, 0, look.Z)
			if flatLook.Magnitude < 0.05 then
				flatLook = Vector3.zAxis
			end
			body.CFrame = CFrame.lookAt(body.Position + Vector3.new(0, 3, 0), body.Position + flatLook.Unit * 10)
			body.AssemblyLinearVelocity = Vector3.zero
			body.AssemblyAngularVelocity = Vector3.zero
		end
	end)

	model.Parent = workspace
	body.CFrame = spawnCFrame

	-- register and start managing
	local data: VehicleData = {
		Model = model,
		Owner = player,
		Def = definition,
		Seat = seat,
		Body = body,
		Wheels = wheels,
		CurrentSpeed = 0,
		Headlights = headlights,
		BrakeLights = brakeLights,
		HeadlightsOn = false,
		EngineSound = engineSound,
		Unlocked = model:GetAttribute("Unlocked") :: boolean,
		LastNetworkOwner = nil,
		OccupantChanged = nil,
	}
	activeVehicles[model] = data

	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occupant = seat.Occupant
		if occupant then
			local occupantPlayer = Players:GetPlayerFromCharacter(occupant.Parent)
			if occupantPlayer and occupantPlayer ~= player and not model:GetAttribute("Unlocked") then
				occupant.Jump = true
				task.wait(0.1)
				occupant.Jump = true
				local hud = Remotes.getEvent("HUDState")
				if occupantPlayer and hud then
					hud:FireClient(occupantPlayer, "Notify", "This vehicle is locked", "error")
				end
			end
		end
	end)

	model.Destroying:Connect(function()
		local data = activeVehicles[model]
		if data and data.OccupantChanged then
			data.OccupantChanged:Disconnect()
		end
		activeVehicles[model] = nil
	end)

	return model
end

function VehicleService.despawnVehicle(model: Model)
	if activeVehicles[model] then
		model:Destroy()
	end
end

function VehicleService.getOwnedVehicleModels(player: Player): {Model}
	local list: {Model} = {}
	for model, data in pairs(activeVehicles) do
		if data.Owner == player then
			table.insert(list, model)
		end
	end
	return list
end

function VehicleService.countSpawned(player: Player): number
	return playerVehicleCount[player] or 0
end

-- ================================================================ drive loop

RunService.Heartbeat:Connect(function(dt)
	for model, data in pairs(activeVehicles) do
		local seat = data.Seat
		local occupant = seat.Occupant
		local throttle = 0
		local steer = 0
		local driven = false

		if occupant and occupant.Health > 0 then
			local occupantPlayer = Players:GetPlayerFromCharacter(occupant.Parent)
			if occupantPlayer then
				if occupantPlayer == data.Owner or model:GetAttribute("Unlocked") then
					driven = true
					throttle = seat.Throttle
					steer = seat.Steer

					-- hand network ownership to the driver for smooth physics (only on change)
					if data.LastNetworkOwner ~= occupantPlayer then
						data.LastNetworkOwner = occupantPlayer
						for _, part in ipairs(model:GetDescendants()) do
							if part:IsA("BasePart") then
								part:SetNetworkOwner(occupantPlayer)
							end
						end
					end
				else
					-- locked: eject
					occupant.Jump = true
				end
			end
		end

		local definition = data.Def
		local targetSpeed = throttle * definition.TopSpeed
		if throttle < 0 then
			targetSpeed = throttle * definition.TopSpeed * 0.45
		end

		local rate = definition.Acceleration
		if throttle == 0 or (data.CurrentSpeed ~= 0 and math.sign(data.CurrentSpeed) ~= math.sign(targetSpeed) and targetSpeed ~= 0) then
			rate = definition.BrakeForce
		end

		local newSpeed = data.CurrentSpeed
		if newSpeed < targetSpeed then
			newSpeed = math.min(targetSpeed, newSpeed + rate * dt)
		else
			newSpeed = math.max(targetSpeed, newSpeed - rate * dt)
		end
		if throttle == 0 and math.abs(newSpeed) < 2 then
			newSpeed = 0
		end
		data.CurrentSpeed = newSpeed

		for _, wheel in ipairs(data.Wheels) do
			if wheel.SteerServo then
				wheel.SteerServo.TargetAngle = -steer * 26
			end
			if wheel.DriveMotor then
				wheel.DriveMotor.AngularVelocity = -newSpeed / definition.WheelRadius
			end
		end

		-- brake lights
		local braking = throttle < 0 or (throttle == 0 and math.abs(newSpeed) > 1)
		for _, light in ipairs(data.BrakeLights) do
			if braking then
				light.Material = Enum.Material.Neon
				light.Color = Color3.fromRGB(255, 40, 40)
			else
				light.Material = Enum.Material.SmoothPlastic
				light.Color = Color3.fromRGB(120, 20, 20)
			end
		end

		-- engine sound
		if data.EngineSound then
			if driven then
				if not data.EngineSound.IsPlaying then
					data.EngineSound:Play()
				end
				local ratio = math.abs(newSpeed) / definition.TopSpeed
				data.EngineSound.PlaybackSpeed = 0.55 + ratio * 0.9
				data.EngineSound.Volume = 0.35 + ratio * 0.3
			else
				data.EngineSound.Volume = 0
				if data.EngineSound.IsPlaying then
					data.EngineSound:Stop()
				end
			end
		end

		-- flip prompt visibility
		local flipPrompt = data.Body:FindFirstChild("FlipPrompt")
		if flipPrompt and flipPrompt:IsA("ProximityPrompt") then
			local up = data.Body.CFrame.UpVector
			flipPrompt.Enabled = up.Y < 0.2
		end
	end
end)

-- ================================================================ remote actions

local function notify(player: Player, message: string, kind: string?)
	local hud = Remotes.getEvent("HUDState")
	if hud then
		hud:FireClient(player, "Notify", message, kind or "info")
	end
end

local function handleSpawn(player: Player, vehicleId: any)
	if type(vehicleId) ~= "string" then
		return
	end
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return
	end
	local owned = false
	for _, id in ipairs(profile.OwnedVehicles) do
		if id == vehicleId then
			owned = true
			break
		end
	end
	if not owned then
		notify(player, "You don't own that vehicle", "error")
		return
	end
	if (playerVehicleCount[player] or 0) >= Config.Vehicles.MaxSpawnedPerPlayer then
		notify(player, "You already have " .. Config.Vehicles.MaxSpawnedPerPlayer .. " vehicles out", "error")
		return
	end

	local root = Util.getRoot(player)
	if not root then
		return
	end
	local forward = root.CFrame.LookVector
	local spawnCFrame = CFrame.lookAt(root.Position + forward * 12 + Vector3.new(0, 4, 0), root.Position + forward * 40)

	local model = VehicleService.spawnVehicle(player, vehicleId, spawnCFrame)
	if model then
		playerVehicleCount[player] = (playerVehicleCount[player] or 0) + 1
		model.Destroying:Connect(function()
			playerVehicleCount[player] = math.max(0, (playerVehicleCount[player] or 1) - 1)
		end)
		notify(player, "Spawned your " .. model.Name, "success")
	end
end

local function handleDespawn(player: Player, model: any)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return
	end
	local data = activeVehicles[model]
	if not data or data.Owner ~= player then
		return
	end
	model:Destroy()
	notify(player, "Vehicle stored", "success")
end

local function handlePaint(player: Player, model: any, color: any)
	if typeof(model) ~= "Instance" or not model:IsA("Model") or typeof(color) ~= "Color3" then
		return
	end
	local data = activeVehicles[model]
	if not data or data.Owner ~= player then
		return
	end
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") and part:GetAttribute("Paintable") then
			part.Color = color
		end
	end
	local profile = DataServiceModule.getProfile(player)
	if profile then
		profile.VehicleColors[data.Def.Id] = { math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255) }
		DataServiceModule.markDirty(player)
	end
	notify(player, "Resprayed", "success")
end

local function handleLock(player: Player, model: any, unlocked: any)
	if typeof(model) ~= "Instance" or not model:IsA("Model") or type(unlocked) ~= "boolean" then
		return
	end
	local data = activeVehicles[model]
	if not data or data.Owner ~= player then
		return
	end
	model:SetAttribute("Unlocked", unlocked)
	local root = Util.getRoot(player)
	if root then
		local effects = Remotes.getEvent("Effects")
		if effects then
			effects:FireAllClients({ Type = "Sound", Name = "VehicleLock", Position = root.Position })
		end
	end
	notify(player, unlocked and "Vehicle unlocked" or "Vehicle locked", "success")
end

local function handleToggleHeadlights(player: Player, model: any)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return
	end
	local data = activeVehicles[model]
	if not data or data.Owner ~= player then
		return
	end
	data.HeadlightsOn = not data.HeadlightsOn
	for _, light in ipairs(data.Headlights) do
		local spot = light:FindFirstChildOfClass("SpotLight")
		if spot then
			spot.Brightness = data.HeadlightsOn and 3 or 0
		end
		light.Material = data.HeadlightsOn and Enum.Material.Neon or Enum.Material.SmoothPlastic
		light.Color = data.HeadlightsOn and Color3.fromRGB(255, 245, 200) or Color3.fromRGB(150, 145, 130)
	end
end

-- ================================================================ lifecycle

function VehicleService.wire(dataService: any, _services: {[string]: any})
	DataServiceModule = dataService
end

function VehicleService.start()
	VehicleRemote = Remotes.getEvent("Vehicle") :: RemoteEvent
	VehicleStateRemote = Remotes.getEvent("VehicleState") :: RemoteEvent

	VehicleRemote.OnServerEvent:Connect(function(player, action, a, b)
		if type(action) ~= "string" then
			return
		end
		if action == "Spawn" then
			handleSpawn(player, a)
		elseif action == "Despawn" then
			handleDespawn(player, a)
		elseif action == "Paint" then
			handlePaint(player, a, b)
		elseif action == "Lock" then
			handleLock(player, a, b == true)
		elseif action == "Headlights" then
			handleToggleHeadlights(player, a)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		for model, data in pairs(activeVehicles) do
			if data.Owner == player then
				model:Destroy()
			end
		end
		playerVehicleCount[player] = nil
	end)
end

return VehicleService
