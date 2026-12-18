--!strict
-- NEIGHBOURS // MapService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Bridges your existing NEIGHBOURS map with the systems.
--
-- HOW MAP INTEGRATION WORKS:
-- 1. For each location below, the service first looks for a part named exactly like the
--    trigger name (e.g. "Neighbours_GunShop") anywhere in Workspace. If you place one,
--    the system attaches itself to YOUR part and builds nothing.
-- 2. If no part exists, it builds a compact styled building at the configured CFrame so
--    the game is playable out of the box. Your existing map is never modified or removed.
-- All built objects live in a single "NeighboursLocations" folder — move or delete it freely.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))

local MapService = {}

local DataServiceModule: any = nil
local EconomyService: any = nil
local ShopService: any = nil
local DealershipService: any = nil
local SafeZoneService: any = nil
local JobService: any = nil

local locationsFolder: Folder

-- Anchor for all fallback buildings. Move the built folder in Studio instead of editing here,
-- or place your own trigger parts with the names below.
local DOWNTOWN_ANCHOR = CFrame.new(60, 0.5, 40)

local LOCATION_SPOTS: {[string]: CFrame} = {
	GunShop = DOWNTOWN_ANCHOR * CFrame.new(0, 0, 0),
	ClothingStore = DOWNTOWN_ANCHOR * CFrame.new(-40, 0, 0),
	BarberShop = DOWNTOWN_ANCHOR * CFrame.new(-80, 0, 0),
	Bank = DOWNTOWN_ANCHOR * CFrame.new(40, 0, 0),
	ConvenienceStore = DOWNTOWN_ANCHOR * CFrame.new(80, 0, 0),
	Dealership = DOWNTOWN_ANCHOR * CFrame.new(0, 0, 60),
	JobHub = DOWNTOWN_ANCHOR * CFrame.new(-40, 0, 60),
	SafeZone = DOWNTOWN_ANCHOR * CFrame.new(40, 0, 60),
	SafeZone2 = DOWNTOWN_ANCHOR * CFrame.new(-80, 0, 60),
	ATM = DOWNTOWN_ANCHOR * CFrame.new(20, 0, 20),
	ATM2 = DOWNTOWN_ANCHOR * CFrame.new(-60, 0, 20),
	ATM3 = DOWNTOWN_ANCHOR * CFrame.new(60, 0, 80),
	House = DOWNTOWN_ANCHOR * CFrame.new(100, 0, 0),
	House2 = DOWNTOWN_ANCHOR * CFrame.new(100, 0, 30),
	Garage = DOWNTOWN_ANCHOR * CFrame.new(0, 0, -30),
}

-- ================================================================ building helpers

local function buildWalls(model: Model, cframe: CFrame, width: number, depth: number, height: number, wallColor: Color3)
	local thickness = 0.6
	-- back wall
	Util.part({
		Name = "WallBack", Size = Vector3.new(width, height, thickness), Color = wallColor,
		Material = Enum.Material.Concrete, CFrame = cframe * CFrame.new(0, height / 2, depth / 2), Parent = model,
	})
	-- left wall
	Util.part({
		Name = "WallLeft", Size = Vector3.new(thickness, height, depth), Color = wallColor,
		Material = Enum.Material.Concrete, CFrame = cframe * CFrame.new(-width / 2, height / 2, 0), Parent = model,
	})
	-- right wall
	Util.part({
		Name = "WallRight", Size = Vector3.new(thickness, height, depth), Color = wallColor,
		Material = Enum.Material.Concrete, CFrame = cframe * CFrame.new(width / 2, height / 2, 0), Parent = model,
	})
	-- front wall split by a door gap
	local doorWidth = 5
	local sideWidth = (width - doorWidth) / 2
	Util.part({
		Name = "WallFrontL", Size = Vector3.new(sideWidth, height, thickness), Color = wallColor,
		Material = Enum.Material.Concrete, CFrame = cframe * CFrame.new(-(doorWidth / 2 + sideWidth / 2), height / 2, -depth / 2), Parent = model,
	})
	Util.part({
		Name = "WallFrontR", Size = Vector3.new(sideWidth, height, thickness), Color = wallColor,
		Material = Enum.Material.Concrete, CFrame = cframe * CFrame.new(doorWidth / 2 + sideWidth / 2, height / 2, -depth / 2), Parent = model,
	})
	Util.part({
		Name = "DoorTop", Size = Vector3.new(doorWidth, height - 6, thickness), Color = wallColor,
		Material = Enum.Material.Concrete, CFrame = cframe * CFrame.new(0, height - (height - 6) / 2, -depth / 2), Parent = model,
	})
	-- roof
	Util.part({
		Name = "Roof", Size = Vector3.new(width + 1, 0.5, depth + 1), Color = Color3.fromRGB(35, 35, 40),
		Material = Enum.Material.Concrete, CFrame = cframe * CFrame.new(0, height + 0.25, 0), Parent = model,
	})
	-- interior light
	local lightPart = Util.part({
		Name = "CeilingLight", Size = Vector3.new(width * 0.5, 0.2, depth * 0.5), Color = Color3.fromRGB(255, 250, 230),
		Material = Enum.Material.Neon, CanCollide = false, CFrame = cframe * CFrame.new(0, height - 0.4, 0), Parent = model,
	})
	local light = Instance.new("PointLight")
	light.Brightness = 1.5
	light.Range = 40
	light.Parent = lightPart
end

local function buildSign(model: Model, cframe: CFrame, width: number, height: number, text: string, color: Color3)
	local sign = Util.part({
		Name = "Sign", Size = Vector3.new(width, height, 0.3), Color = Color3.fromRGB(15, 15, 18),
		Material = Enum.Material.SmoothPlastic, CFrame = cframe, Parent = model,
	})
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.CanvasSize = Vector2.new(400, 100)
	surface.Parent = sign
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = surface
	return sign
end

local function buildCounter(model: Model, cframe: CFrame, offset: CFrame): BasePart
	return Util.part({
		Name = "Counter", Size = Vector3.new(6, 3, 1.5), Color = Color3.fromRGB(50, 50, 58),
		Material = Enum.Material.Wood, CFrame = cframe * offset, Parent = model,
	})
end

-- Builds a fallback building and returns (model, counterPart)
local function buildBuilding(name: string, spot: CFrame, signText: string, accentColor: Color3): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = "NeighboursBuilding_" .. name

	local floor = Util.part({
		Name = "Floor", Size = Vector3.new(20, 1, 16), Color = Color3.fromRGB(40, 40, 46),
		Material = Enum.Material.Concrete, CFrame = spot * CFrame.new(0, 0.5, 0), Parent = model,
	})
	local baseCFrame = spot * CFrame.new(0, 1, 0)
	buildWalls(model, baseCFrame, 20, 16, 10, Color3.fromRGB(60, 60, 68))
	buildSign(model, spot * CFrame.new(0, 11.5, -8.2), 14, 2.2, signText, accentColor)
	local counter = buildCounter(model, baseCFrame, CFrame.new(0, 1.5, 4))

	model.Parent = locationsFolder
	return model, counter
end

local function findTrigger(triggerName: string): BasePart?
	for _, descendant in ipairs(workspace:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant.Name == triggerName then
			return descendant
		end
	end
	return nil
end

-- ================================================================ location setup

local function setupGunShop()
	local trigger = findTrigger("Neighbours_GunShop")
	if trigger then
		ShopService.registerGunShop(trigger)
		return
	end
	local model, counter = buildBuilding("GunShop", LOCATION_SPOTS.GunShop, "AMMU-NATION STREET", Color3.fromRGB(255, 196, 37))
	ShopService.registerGunShop(counter)
end

local function setupClothingStore()
	local trigger = findTrigger("Neighbours_ClothingStore")
	if trigger then
		ShopService.registerClothingStore(trigger)
		return
	end
	local model, counter = buildBuilding("ClothingStore", LOCATION_SPOTS.ClothingStore, "FRESH FITS", Color3.fromRGB(120, 200, 255))
	ShopService.registerClothingStore(counter)
end

local function setupBarberShop()
	local trigger = findTrigger("Neighbours_BarberShop")
	if trigger then
		ShopService.registerBarberShop(trigger)
		return
	end
	local model, counter = buildBuilding("BarberShop", LOCATION_SPOTS.BarberShop, "BARBER", Color3.fromRGB(235, 77, 61))
	ShopService.registerBarberShop(counter)
end

local function setupConvenienceStore()
	local trigger = findTrigger("Neighbours_ConvenienceStore")
	if trigger then
		ShopService.registerConvenienceStore(trigger)
		return
	end
	local model, counter = buildBuilding("ConvenienceStore", LOCATION_SPOTS.ConvenienceStore, "24/7 CORNER SHOP", Color3.fromRGB(88, 200, 120))
	ShopService.registerConvenienceStore(counter)
end

local function setupBank()
	local trigger = findTrigger("Neighbours_Bank")
	if trigger then
		EconomyService.registerAtm(trigger)
		return
	end
	local model, counter = buildBuilding("Bank", LOCATION_SPOTS.Bank, "NEIGHBOURS BANK", Color3.fromRGB(88, 200, 120))
	-- bank interior: counter works as ATM
	EconomyService.registerAtm(counter)
end

local function setupDealership()
	local trigger = findTrigger("Neighbours_Dealership")
	if trigger then
		DealershipService.registerDealershipPad(trigger)
		return
	end
	local spot = LOCATION_SPOTS.Dealership
	local model = Instance.new("Model")
	model.Name = "NeighboursBuilding_Dealership"
	local pad = Util.part({
		Name = "Neighbours_DealershipPad", Size = Vector3.new(40, 1, 34), Color = Color3.fromRGB(30, 30, 36),
		Material = Enum.Material.Concrete, CFrame = spot * CFrame.new(0, 0.5, 0), Parent = model,
	})
	buildSign(model, spot * CFrame.new(0, 9, -18), 24, 3, "PRESTIGE MOTORS", Color3.fromRGB(255, 196, 37))
	model.Parent = locationsFolder
	DealershipService.registerDealershipPad(pad)
end

local function setupSafeZone(spotKey: string, triggerName: string, radius: number)
	local trigger = findTrigger(triggerName)
	if trigger then
		SafeZoneService.registerSafeZone(trigger, radius)
		return
	end
	local zone = Util.part({
		Name = triggerName, Size = Vector3.new(radius * 2, 30, radius * 2), Transparency = 1,
		Anchored = true, CanCollide = false, CanQuery = false, CFrame = LOCATION_SPOTS[spotKey] * CFrame.new(0, 15, 0),
		Parent = locationsFolder,
	})
	-- subtle ground marker
	Util.part({
		Name = triggerName .. "_Ground", Size = Vector3.new(radius * 2, 0.15, radius * 2), Color = Color3.fromRGB(88, 200, 120),
		Material = Enum.Material.Neon, Transparency = 0.75, CanCollide = false, CanQuery = false,
		CFrame = LOCATION_SPOTS[spotKey] * CFrame.new(0, 0.1, 0), Parent = locationsFolder,
	})
	SafeZoneService.registerSafeZone(zone, radius)
end

local function setupAtm(spotKey: string)
	local trigger = findTrigger("Neighbours_ATM_" .. spotKey)
	if trigger then
		EconomyService.registerAtm(trigger)
		return
	end
	local atm = Util.part({
		Name = "Neighbours_ATM_" .. spotKey, Size = Vector3.new(3, 4.5, 1.5), Color = Color3.fromRGB(30, 32, 38),
		Material = Enum.Material.Metal, CFrame = LOCATION_SPOTS[spotKey] * CFrame.new(0, 2.25, 0), Parent = locationsFolder,
	})
	Util.part({
		Name = "ATMScreen", Size = Vector3.new(2.2, 1.6, 0.1), Color = Color3.fromRGB(88, 200, 120),
		Material = Enum.Material.Neon, CFrame = LOCATION_SPOTS[spotKey] * CFrame.new(0, 2.8, -0.8), Parent = locationsFolder,
	})
	EconomyService.registerAtm(atm)
end

local function setupHouse(spotKey: string, triggerName: string)
	if findTrigger(triggerName) then
		return
	end
	local spot = LOCATION_SPOTS[spotKey]
	local model = Instance.new("Model")
	model.Name = "NeighboursBuilding_House_" .. spotKey
	Util.part({
		Name = "Floor", Size = Vector3.new(16, 1, 14), Color = Color3.fromRGB(70, 60, 52),
		Material = Enum.Material.Wood, CFrame = spot * CFrame.new(0, 0.5, 0), Parent = model,
	})
	buildWalls(model, spot * CFrame.new(0, 1, 0), 16, 14, 8, Color3.fromRGB(120, 100, 80))
	buildSign(model, spot * CFrame.new(0, 9.5, -7.2), 8, 1.6, "HOME", Color3.fromRGB(255, 220, 150))
	-- couch for sitting
	local couch = Util.part({
		Name = "Couch", Size = Vector3.new(6, 1.4, 2.5), Color = Color3.fromRGB(90, 60, 70),
		Material = Enum.Material.Fabric, CFrame = spot * CFrame.new(0, 2.2, 4), Parent = model,
	})
	local seat = Instance.new("Seat")
	seat.Size = Vector3.new(5.5, 0.4, 2.2)
	seat.Color = Color3.fromRGB(110, 75, 85)
	seat.Material = Enum.Material.Fabric
	seat.CFrame = spot * CFrame.new(0, 3.1, 4)
	seat.Parent = model
	model.Parent = locationsFolder
end

local function setupGarage()
	local trigger = findTrigger("Neighbours_Garage")
	if trigger then
		return
	end
	local spot = LOCATION_SPOTS.Garage
	local model = Instance.new("Model")
	model.Name = "NeighboursBuilding_Garage"
	Util.part({
		Name = "GaragePad", Size = Vector3.new(16, 0.5, 16), Color = Color3.fromRGB(25, 25, 30),
		Material = Enum.Material.Concrete, CFrame = spot * CFrame.new(0, 0.25, 0), Parent = model,
	})
	buildSign(model, spot * CFrame.new(0, 6, -8), 10, 1.8, "GARAGE", Color3.fromRGB(160, 160, 172))
	model.Parent = locationsFolder
end

-- ================================================================ lifecycle

function MapService.wire(dataService: any, services: {[string]: any})
	DataServiceModule = dataService
	EconomyService = services["EconomyService"]
	ShopService = services["ShopService"]
	DealershipService = services["DealershipService"]
	SafeZoneService = services["SafeZoneService"]
	JobService = services["JobService"]
end

function MapService.start()
	locationsFolder = Instance.new("Folder")
	locationsFolder.Name = "NeighboursLocations"
	locationsFolder.Parent = workspace

	setupGunShop()
	setupClothingStore()
	setupBarberShop()
	setupConvenienceStore()
	setupBank()
	setupDealership()
	setupSafeZone("SafeZone", "Neighbours_SafeZone", 40)
	setupSafeZone("SafeZone2", "Neighbours_SafeZone2", 40)
	setupAtm("ATM")
	setupAtm("ATM2")
	setupAtm("ATM3")
	setupHouse("House", "Neighbours_House")
	setupHouse("House2", "Neighbours_House2")
	setupGarage()
	JobService.setupJobHub(LOCATION_SPOTS.JobHub, "Neighbours_JobHub")

	print("[Neighbours] Map locations ready. Trigger part names you can place in your own map:")
	print("  Neighbours_GunShop, Neighbours_ClothingStore, Neighbours_BarberShop,")
	print("  Neighbours_ConvenienceStore, Neighbours_Bank, Neighbours_Dealership,")
	print("  Neighbours_SafeZone, Neighbours_SafeZone2, Neighbours_ATM_ATM,")
	print("  Neighbours_House, Neighbours_House2, Neighbours_Garage, Neighbours_JobHub")
end

return MapService
