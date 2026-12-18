--!strict
-- NEIGHBOURS // Remotes
-- ModuleScript named "Remotes" inside ReplicatedStorage > NeighboursShared (Folder)
-- The server creates every RemoteEvent/Function at startup. The client only ever waits for them,
-- so you never have to build remote objects by hand in Studio.

local Remotes = {}

local FOLDER_NAME = "NeighboursRemotes"

-- name -> className
local DEFINITIONS: {[string]: string} = {
	Combat = "RemoteEvent",
	Weapon = "RemoteEvent",
	WeaponEquip = "RemoteEvent",
	Economy = "RemoteEvent",
	EconomyQuery = "RemoteFunction",
	Vehicle = "RemoteEvent",
	VehicleState = "RemoteEvent",
	Inventory = "RemoteEvent",
	Shop = "RemoteFunction",
	CharacterCustom = "RemoteEvent",
	Interaction = "RemoteEvent",
	Job = "RemoteEvent",
	HUDState = "RemoteEvent",
	Effects = "RemoteEvent",
	SettingsState = "RemoteEvent",
}

local function getFolder(): Instance
	local existing = game:GetService("ReplicatedStorage"):FindFirstChild(FOLDER_NAME)
	if existing then
		return existing
	end
	if game:GetService("RunService"):IsServer() then
		local folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = game:GetService("ReplicatedStorage")
		return folder
	end
	-- client: wait for the server to build it
	return game:GetService("ReplicatedStorage"):WaitForChild(FOLDER_NAME, 30) or game:GetService("ReplicatedStorage"):WaitForChild(FOLDER_NAME)
end

-- SERVER ONLY: builds every remote once, at bootstrap
function Remotes.createServerRemotes()
	assert(game:GetService("RunService"):IsServer(), "Remotes.createServerRemotes is server-only")
	local folder = getFolder()
	for name, className in pairs(DEFINITIONS) do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new(className :: string)
			remote.Name = name
			remote.Parent = folder
		end
	end
end

-- Returns a remote by name, waiting for it on the client
function Remotes.get(name: string): (RemoteEvent | RemoteFunction)?
	local className = DEFINITIONS[name]
	if not className then
		warn("[Neighbours] Unknown remote requested: " .. tostring(name))
		return nil
	end
	local folder = getFolder()
	local remote = folder:WaitForChild(name, 30)
	if not remote then
		warn("[Neighbours] Remote never arrived: " .. name)
		return nil
	end
	return remote :: any
end

function Remotes.getEvent(name: string): RemoteEvent?
	local r = Remotes.get(name)
	if r and r:IsA("RemoteEvent") then
		return r
	end
	return nil
end

function Remotes.getFunction(name: string): RemoteFunction?
	local r = Remotes.get(name)
	if r and r:IsA("RemoteFunction") then
		return r
	end
	return nil
end

return Remotes
