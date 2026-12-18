--!strict
-- NEIGHBOURS // Server Bootstrap
-- Script named "NeighboursServer" placed directly in ServerScriptService.
-- All service ModuleScripts below are children of this Script.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))

Remotes.createServerRemotes()

local script = script :: Instance & {NeighboursServerModules: Folder}
local Modules = script:WaitForChild("NeighboursServerModules")

local serviceNames = {
	"DataService",
	"EconomyService",
	"RagdollService",
	"CombatService",
	"InventoryService",
	"WeaponService",
	"VehicleService",
	"DealershipService",
	"CharacterService",
	"ShopService",
	"JobService",
	"InteractionService",
	"SafeZoneService",
	"MapService",
}

local started: {[string]: any} = {}

for _, name in ipairs(serviceNames) do
	local module = Modules:WaitForChild(name)
	local service = require(module)
	started[name] = service
	print("[Neighbours] Loaded service: " .. name)
end

-- Dependency wiring
local DataService = started["DataService"]
for _, name in ipairs(serviceNames) do
	local service = started[name]
	if type(service) == "table" and service.wire then
		service.wire(DataService, started)
	end
end

for _, name in ipairs(serviceNames) do
	local service = started[name]
	if type(service) == "table" and service.start then
		task.spawn(function()
			local ok, err = pcall(function()
				service:start()
			end)
			if not ok then
				warn("[Neighbours] Service failed to start: " .. name .. " - " .. tostring(err))
			end
		end)
	end
end

print("[Neighbours] All services started.")
