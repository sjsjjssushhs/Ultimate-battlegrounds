--!strict
-- NEIGHBOURS // JobService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Two repeatable jobs: pizza delivery (waypoint beacons) and trash collection (bags
-- scattered around the job hub). All payouts are server-authoritative.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))

local JobService = {}

local DataServiceModule: any = nil

local jobFolder: Folder
local activeJobs: {[Player]: {Type: string, Step: number, Total: number, Beacon: BasePart?}} = {}

local TRASH_BAG_OFFSETS = {
	Vector3.new(25, 1, 10), Vector3.new(-30, 1, 18), Vector3.new(12, 1, -28),
	Vector3.new(-18, 1, -22), Vector3.new(38, 1, -8), Vector3.new(-40, 1, -4),
	Vector3.new(8, 1, 32), Vector3.new(30, 1, 28),
}

local DELIVERY_POINTS = {
	Vector3.new(90, 2, -20), Vector3.new(-90, 2, 30), Vector3.new(140, 2, 60),
	Vector3.new(-130, 2, -40), Vector3.new(20, 2, -90), Vector3.new(-20, 2, 110),
}

local function notify(player: Player, message: string, kind: string?)
	local hud = Remotes.getEvent("HUDState")
	if hud then
		hud:FireClient(player, "Notify", message, kind or "info")
	end
end

local function pay(player: Player, amount: number, reason: string)
	DataServiceModule.addCash(player, amount)
	notify(player, reason .. " +" .. Util.formatMoney(amount), "success")
	local root = Util.getRoot(player)
	local effects = Remotes.getEvent("Effects")
	if root and effects then
		effects:FireAllClients({ Type = "Sound", Name = "Cash", Position = root.Position })
	end
end

-- ================================================================ beacons

local function makeBeacon(position: Vector3, labelText: string): BasePart
	local beacon = Util.part({
		Name = "JobBeacon", Size = Vector3.new(3, 6, 3), Transparency = 0.55,
		Color = Color3.fromRGB(255, 196, 37), Material = Enum.Material.Neon, CanCollide = false,
		CFrame = CFrame.new(position), Parent = jobFolder,
	})
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = labelText
	prompt.ObjectText = "Job"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = beacon
	return beacon
end

-- ================================================================ pizza delivery

local function nextDelivery(player: Player)
	local job = activeJobs[player]
	if not job then
		return
	end
	if job.Beacon then
		job.Beacon:Destroy()
	end
	job.Step += 1
	if job.Step > job.Total then
		pay(player, Config.Jobs.PizzaPay * 0.5, "Delivery bonus!")
		notify(player, "Shift complete! Grab another run at the job hub.", "success")
		activeJobs[player] = nil
		return
	end

	local point = DELIVERY_POINTS[math.random(1, #DELIVERY_POINTS)]
	local beacon = makeBeacon(point, "Deliver pizza")
	job.Beacon = beacon

	local prompt = beacon:FindFirstChildOfClass("ProximityPrompt")
	prompt.HoldDuration = 0.5
	prompt.Triggered:Connect(function(who)
		if who ~= player then
			return
		end
		local currentJob = activeJobs[who]
		if not currentJob or currentJob.Beacon ~= beacon then
			return
		end
		pay(who, Config.Jobs.PizzaPay, "Pizza delivered")
		nextDelivery(who)
	end)
end

local function startPizzaJob(player: Player)
	if activeJobs[player] then
		notify(player, "Finish your current job first", "error")
		return
	end
	activeJobs[player] = { Type = "Pizza", Step = 0, Total = Config.Jobs.PizzaDeliveries, Beacon = nil }
	notify(player, "Pizza run started — follow the beacons", "success")
	nextDelivery(player)
end

-- ================================================================ trash collection

local function startTrashJob(player: Player)
	if activeJobs[player] then
		notify(player, "Finish your current job first", "error")
		return
	end
	activeJobs[player] = { Type = "Trash", Step = 0, Total = Config.Jobs.TrashBags, Beacon = nil }

	-- spawn bags around the job hub
	local hubCFrame = jobHubCFrame
	for index = 1, Config.Jobs.TrashBags do
		local offset = TRASH_BAG_OFFSETS[(index - 1) % #TRASH_BAG_OFFSETS + 1]
		local bag = Util.part({
			Name = "TrashBag", Size = Vector3.new(2, 2, 2), Color = Color3.fromRGB(25, 28, 25),
			Material = Enum.Material.SmoothPlastic, CFrame = hubCFrame * offset, Parent = jobFolder,
		})
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Collect bag"
		prompt.ObjectText = "Trash"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.MaxActivationDistance = 7
		prompt.HoldDuration = 0.4
		prompt.RequiresLineOfSight = false
		prompt.Parent = bag
		prompt.Triggered:Connect(function(who)
			local job = activeJobs[who]
			if not job or job.Type ~= "Trash" then
				return
			end
			bag:Destroy()
			pay(who, Config.Jobs.TrashPay, "Bag collected")
			job.Step += 1
			if job.Step >= job.Total then
				notify(who, "Trash shift complete!", "success")
				activeJobs[who] = nil
			else
				notify(who, job.Step .. "/" .. job.Total .. " bags collected", "info")
			end
		end)
	end
	notify(player, "Trash shift started — collect the bags around the hub", "success")
end

local jobHubCFrame = CFrame.new()

-- ================================================================ lifecycle

function JobService.setupJobHub(spot: CFrame, triggerName: string)
	jobHubCFrame = spot

	local model = Instance.new("Model")
	model.Name = "NeighboursBuilding_JobHub"

	Util.part({
		Name = "JobHubPad", Size = Vector3.new(18, 1, 14), Color = Color3.fromRGB(40, 40, 46),
		Material = Enum.Material.Concrete, CFrame = spot * CFrame.new(0, 0.5, 0), Parent = model,
	})
	Util.part({
		Name = "JobHubSign", Size = Vector3.new(10, 2.4, 0.3), Color = Color3.fromRGB(15, 15, 18),
		Material = Enum.Material.SmoothPlastic, CFrame = spot * CFrame.new(0, 7, -7), Parent = model,
	})
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.CanvasSize = Vector2.new(400, 100)
	surface.Parent = model:FindFirstChild("JobHubSign")
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 196, 37)
	label.Text = "WORK · EARN"
	label.Parent = surface

	model.Parent = jobFolder

	-- pizza start prompt
	local pizzaTrigger = Util.part({
		Name = "PizzaJobTrigger", Size = Vector3.new(3, 6, 3), Transparency = 1, CanCollide = false,
		CFrame = spot * CFrame.new(-4, 4, 0), Parent = model,
	})
	local pizzaPrompt = Instance.new("ProximityPrompt")
	pizzaPrompt.ActionText = "Start pizza run"
	pizzaPrompt.ObjectText = "Pizza Delivery · $" .. Config.Jobs.PizzaPay .. "/drop"
	pizzaPrompt.KeyboardKeyCode = Enum.KeyCode.E
	pizzaPrompt.MaxActivationDistance = 8
	pizzaPrompt.RequiresLineOfSight = false
	pizzaPrompt.Parent = pizzaTrigger
	pizzaPrompt.Triggered:Connect(startPizzaJob)

	-- trash start prompt
	local trashTrigger = Util.part({
		Name = "TrashJobTrigger", Size = Vector3.new(3, 6, 3), Transparency = 1, CanCollide = false,
		CFrame = spot * CFrame.new(4, 4, 0), Parent = model,
	})
	local trashPrompt = Instance.new("ProximityPrompt")
	trashPrompt.ActionText = "Start trash shift"
	trashPrompt.ObjectText = "Trash Collection · $" .. Config.Jobs.TrashPay .. "/bag"
	trashPrompt.KeyboardKeyCode = Enum.KeyCode.E
	trashPrompt.MaxActivationDistance = 8
	trashPrompt.RequiresLineOfSight = false
	trashPrompt.Parent = trashTrigger
	trashPrompt.Triggered:Connect(startTrashJob)
end

function JobService.wire(dataService: any, _services: {[string]: any})
	DataServiceModule = dataService
end

function JobService.start()
	jobFolder = workspace:FindFirstChild("NeighboursLocations") :: Folder
	if not jobFolder then
		jobFolder = Instance.new("Folder")
		jobFolder.Name = "NeighboursLocations"
		jobFolder.Parent = workspace
	end

	Players.PlayerRemoving:Connect(function(player)
		local job = activeJobs[player]
		if job and job.Beacon then
			job.Beacon:Destroy()
		end
		activeJobs[player] = nil
	end)
end

return JobService
