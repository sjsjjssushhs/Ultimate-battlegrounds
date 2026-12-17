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
