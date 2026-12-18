--!strict
-- NEIGHBOURS // Client Bootstrap
-- LocalScript named "NeighboursClient" placed in StarterPlayer > StarterPlayerScripts.
-- All client ModuleScripts below are children of this LocalScript.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local script = script :: Instance & {NeighboursClientModules: Folder}
local Modules = script:WaitForChild("NeighboursClientModules")

local controllerNames = {
	"UIBuilder",
	"EffectsController",
	"HUDController",
	"InputController",
	"Menus",
}

local controllers: {[string]: any} = {}
for _, name in ipairs(controllerNames) do
	local module = Modules:WaitForChild(name)
	controllers[name] = require(module)
	print("[Neighbours] Loaded controller: " .. name)
end

for _, name in ipairs(controllerNames) do
	local controller = controllers[name]
	if type(controller) == "table" and controller.start then
		task.spawn(function()
			local ok, err = pcall(function()
				controller:start(controllers)
			end)
			if not ok then
				warn("[Neighbours] Controller failed to start: " .. name .. " - " .. tostring(err))
			end
		end)
	end
end

print("[Neighbours] Client ready.")
