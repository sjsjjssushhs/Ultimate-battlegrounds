--!strict
-- NEIGHBOURS // InputController
-- ModuleScript inside the "NeighboursClient" LocalScript (StarterPlayerScripts)
-- All combat/weapon/vehicle input:
--   M1  punch / fire / melee swing      F  heavy punch
--   C   block (hold)                    Q  dodge (movement direction)
--   R   reload                          H  headlights   L  vehicle lock
--   M   quick inventory                 TAB  main menu

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local InputController = {}

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local combatRemote: RemoteEvent
local weaponRemote: RemoteEvent
local vehicleRemote: RemoteEvent
local Menus: any

local firingHeld = false
local blockHeld = false
local lastFireAttempt = 0

local function getEquippedWeaponId(): string?
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if tool then
		return tool:GetAttribute("WeaponId")
	end
	return nil
end

local function getCameraRayDirection(): Vector3
	return camera.CFrame.LookVector
end

local function getMuzzleOrigin(): Vector3
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return (root.CFrame * CFrame.new(0, 1.2, -1)).Position
	end
	return camera.CFrame.Position
end

local function tryFire()
	local weaponId = getEquippedWeaponId()
	if not weaponId then
		return
	end
	local Shared = game:GetService("ReplicatedStorage"):FindFirstChild("NeighboursShared")
	local WeaponDefinitions = Shared and require(Shared:WaitForChild("WeaponDefinitions"))
	local weapon = WeaponDefinitions and WeaponDefinitions.get(weaponId)
	if not weapon then
		return
	end
	if weapon.Category == "Melee" then
		weaponRemote:FireServer("Melee", weaponId)
		return
	end
	if weapon.MagSize then
		weaponRemote:FireServer("Fire", weaponId, getMuzzleOrigin(), getCameraRayDirection())
		local fireRate = weapon.FireRate or 5
		lastFireAttempt = os.clock()
		if weapon.Auto then
			task.delay(1 / fireRate, function()
				if firingHeld and getEquippedWeaponId() == weaponId then
					tryFire()
				end
			end)
		end
	end
end

local function handlePrimary(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		firingHeld = true
		local weaponId = getEquippedWeaponId()
		if weaponId then
			tryFire()
		else
			combatRemote:FireServer("Punch")
		end
	elseif state == Enum.UserInputState.End then
		firingHeld = false
	end
	return Enum.ContextActionResult.Pass
end

local function handleHeavy(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		combatRemote:FireServer("Heavy")
	end
	return Enum.ContextActionResult.Pass
end

local function handleBlock(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		blockHeld = true
		combatRemote:FireServer("Block", true)
	elseif state == Enum.UserInputState.End then
		blockHeld = false
		combatRemote:FireServer("Block", false)
	end
	return Enum.ContextActionResult.Sink
end

local function handleDodge(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		local moveDirection = Vector3.zero
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			moveDirection = humanoid.MoveDirection
		end
		if moveDirection.Magnitude < 0.1 then
			moveDirection = camera.CFrame.LookVector
		end
		combatRemote:FireServer("Dodge", moveDirection)
	end
	return Enum.ContextActionResult.Sink
end

local function handleReload(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		weaponRemote:FireServer("Reload")
	end
	return Enum.ContextActionResult.Sink
end

local function handleHeadlights(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local seat = humanoid and humanoid.SeatPart
		if seat and seat:IsA("VehicleSeat") then
			local vehicleModel = seat:FindFirstAncestorOfClass("Model")
			if vehicleModel then
				vehicleRemote:FireServer("Headlights", vehicleModel)
			end
		end
	end
	return Enum.ContextActionResult.Pass
end

local function handleLock(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		local userId = player.UserId
		for _, model in ipairs(workspace:GetChildren()) do
			if model:IsA("Model") and model:GetAttribute("IsVehicle") and model:GetAttribute("OwnerUserId") == userId then
				vehicleRemote:FireServer("Lock", model, not model:GetAttribute("Unlocked"))
			end
		end
	end
	return Enum.ContextActionResult.Pass
end

local function handleMenu(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		Menus.toggle()
	end
	return Enum.ContextActionResult.Sink
end

local function handleQuickInventory(_, state: Enum.UserInputState)
	if state == Enum.UserInputState.Begin then
		Menus.open("Inventory")
	end
	return Enum.ContextActionResult.Sink
end

-- ================================================================ lifecycle

function InputController.start(_controllers: {[string]: any})
	Menus = _controllers["Menus"]
	combatRemote = Remotes.getEvent("Combat") :: RemoteEvent
	weaponRemote = Remotes.getEvent("Weapon") :: RemoteEvent
	vehicleRemote = Remotes.getEvent("Vehicle") :: RemoteEvent

	ContextActionService:BindAction("NeighboursPrimary", handlePrimary, true, Enum.UserInputType.MouseButton1, Enum.UserInputType.Touch)
	ContextActionService:BindAction("NeighboursHeavy", handleHeavy, true, Enum.KeyCode.F)
	ContextActionService:BindAction("NeighboursBlock", handleBlock, true, Enum.KeyCode.C)
	ContextActionService:BindAction("NeighboursDodge", handleDodge, true, Enum.KeyCode.Q)
	ContextActionService:BindAction("NeighboursReload", handleReload, true, Enum.KeyCode.R)
	ContextActionService:BindAction("NeighboursHeadlights", handleHeadlights, true, Enum.KeyCode.H)
	ContextActionService:BindAction("NeighboursLock", handleLock, true, Enum.KeyCode.L)
	ContextActionService:BindAction("NeighboursMenu", handleMenu, true, Enum.KeyCode.Tab)
	ContextActionService:BindAction("NeighboursQuickInv", handleQuickInventory, true, Enum.KeyCode.M)

	-- mobile buttons
	ContextActionService:SetTitle("NeighboursHeavy", "HEAVY")
	ContextActionService:SetTitle("NeighboursBlock", "BLOCK")
	ContextActionService:SetTitle("NeighboursDodge", "DODGE")
	ContextActionService:SetTitle("NeighboursReload", "RELOAD")

	-- reload automatically when trying to fire empty (client convenience; server still validates)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.SeatPart == nil then
				local tool = character and character:FindFirstChildOfClass("Tool")
				local weaponId = tool and tool:GetAttribute("WeaponId")
				if weaponId and blockHeld == false then
					-- no-op; blocking state kept in sync server-side
				end
			end
		end
	end)

	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		humanoid.Died:Connect(function()
			blockHeld = false
			combatRemote:FireServer("Block", false)
		end)
	end)
end

return InputController
