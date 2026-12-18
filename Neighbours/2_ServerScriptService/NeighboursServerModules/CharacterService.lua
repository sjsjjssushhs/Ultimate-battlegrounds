--!strict
-- NEIGHBOURS // CharacterService
-- ModuleScript inside the "NeighboursServer" Script (ServerScriptService)
-- Procedural character customisation: skin tones, hair (built from parts, colourable),
-- streetwear tops/bottoms/accessories. Everything the player owns is saved in their profile
-- and re-applied on every spawn. No clothing template images required.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("NeighboursShared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Util = require(Shared:WaitForChild("Util"))
local ClothingDefinitions = require(Shared:WaitForChild("ClothingDefinitions"))
local SoundIds = require(Shared:WaitForChild("SoundIds"))

local CharacterService = {}

local DataServiceModule: any = nil

local CharacterRemote: RemoteEvent

-- ================================================================ build helpers

local function findLimb(character: Model, name: string): BasePart?
	return character:FindFirstChild(name) :: BasePart?
end

local function weldTo(parent: BasePart, part: BasePart)
	part.CanCollide = false
	part.Massless = true
	part.CFrame = parent.CFrame
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = parent
	weld.Part1 = part
	weld.Parent = part
	part.Parent = parent.Parent
end

local function clearTagged(character: Model, tag: string)
	for _, child in ipairs(character:GetChildren()) do
		if child:GetAttribute("NeighboursPiece") == tag then
			child:Destroy()
		end
	end
end

local function torsoPart(character: Model, name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material, tag: string, clearExisting: boolean?): BasePart?
	local torso = findLimb(character, "UpperTorso") or findLimb(character, "Torso")
	if not torso then
		return nil
	end
	if clearExisting then
		clearTagged(character, tag)
	end
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part:SetAttribute("NeighboursPiece", tag)
	part.CFrame = torso.CFrame * offset
	weldTo(torso, part)
	return part
end

-- ================================================================ appearance application

local function applySkin(character: Model, skinIndex: number)
	local tones = ClothingDefinitions.SkinTones
	local tone = tones[math.clamp(skinIndex, 1, #tones)]
	local bodyColors = character:FindFirstChildOfClass("BodyColors")
	if bodyColors then
		bodyColors.HeadColor3 = tone.Color
		bodyColors.TorsoColor3 = tone.Color
		bodyColors.LeftArmColor3 = tone.Color
		bodyColors.RightArmColor3 = tone.Color
		bodyColors.LeftLegColor3 = tone.Color
		bodyColors.RightLegColor3 = tone.Color
	end
end

local function applyHair(character: Model, hairId: string, colorIndex: number)
	local head = findLimb(character, "Head")
	if not head then
		return
	end
	clearTagged(character, "Hair")

	local hair = ClothingDefinitions.getHair(hairId)
	if not hair or hair.Id == "hair_bald" then
		return
	end

	local colorDef = ClothingDefinitions.HairColors[math.clamp(colorIndex, 1, #ClothingDefinitions.HairColors)]
	local color = colorDef.Color

	local function hairPart(size: Vector3, offset: CFrame, shape: string?): BasePart
		local part = Instance.new("Part")
		part.Name = "HairPiece"
		part.Size = size
		part.Color = color
		part.Material = Enum.Material.Slate
		part:SetAttribute("NeighboursPiece", "Hair")
		if shape == "Ball" then
			part.Shape = Enum.PartType.Ball
		elseif shape == "Cylinder" then
			part.Shape = Enum.PartType.Cylinder
		end
		part.CFrame = head.CFrame * offset
		return part
	end

	if hair.Id == "hair_buzz" then
		local part = hairPart(Vector3.new(1.15, 0.35, 1.15), CFrame.new(0, 0.45, 0))
		weldTo(head, part)
	elseif hair.Id == "hair_afro" then
		local part = hairPart(Vector3.new(1.9, 1.7, 1.9), CFrame.new(0, 0.55, 0), "Ball")
		weldTo(head, part)
	elseif hair.Id == "hair_fade" then
		local part = hairPart(Vector3.new(1.2, 0.3, 1.2), CFrame.new(0, 0.5, 0))
		weldTo(head, part)
		local back = hairPart(Vector3.new(1.1, 0.5, 0.25), CFrame.new(0, 0.28, 0.52))
		weldTo(head, back)
	elseif hair.Id == "hair_dreads" then
		for i = 1, 6 do
			local angle = (i / 6) * math.pi * 2
			local part = hairPart(Vector3.new(0.22, 1.3, 0.22), CFrame.new(math.cos(angle) * 0.55, 0.15, math.sin(angle) * 0.55))
			weldTo(head, part)
		end
		local top = hairPart(Vector3.new(1.25, 0.3, 1.25), CFrame.new(0, 0.5, 0))
		weldTo(head, top)
	end
end

local function applyTop(character: Model, itemId: string)
	local item = ClothingDefinitions.get(itemId)
	if not item or item.Type ~= "Top" then
		return
	end
	local torso = findLimb(character, "UpperTorso") or findLimb(character, "Torso")
	if not torso then
		return
	end
	clearTagged(character, "Top")

	local color = item.DefaultColor
	local thickness = 0.12
	local torsoSize = torso.Size

	if item.Kind == "Hoodie" then
		torsoPart(character, "HoodieBody", torsoSize + Vector3.new(thickness, 0.1, thickness) * 2, CFrame.new(0, 0, 0), color, Enum.Material.Fabric, "Top", true)
		-- hood
		local hood = Instance.new("Part")
		hood.Name = "HoodieHood"
		hood.Size = Vector3.new(1.3, 0.5, 0.4)
		hood.Color = color
		hood.Material = Enum.Material.Fabric
		hood:SetAttribute("NeighboursPiece", "Top")
		hood.CFrame = torso.CFrame * CFrame.new(0, torsoSize.Y / 2 + 0.1, 0.55)
		weldTo(torso, hood)
		-- sleeves
		for _, armName in ipairs({ "RightUpperArm", "LeftUpperArm", "Right Arm", "Left Arm" }) do
			local arm = findLimb(character, armName)
			if arm then
				torsoPart(character, armName .. "Sleeve", arm.Size + Vector3.new(0.14, 0, 0.14), CFrame.new(0, 0, 0), color, Enum.Material.Fabric, "Top", false)
			end
		end
	elseif item.Kind == "Tracksuit" then
		torsoPart(character, "TrackTop", torsoSize + Vector3.new(thickness, 0.1, thickness) * 2, CFrame.new(0, 0, 0), color, Enum.Material.Fabric, "Top", true)
		local stripe = torsoPart(character, "TrackStripe", Vector3.new(torsoSize.X + thickness * 4, 0.12, 0.05), CFrame.new(0, 0, -(torsoSize.Z / 2 + thickness * 2 + 0.01)), Color3.fromRGB(240, 240, 245), Enum.Material.SmoothPlastic, "Top", false)
	elseif item.Kind == "Jacket" then
		torsoPart(character, "JacketBody", torsoSize + Vector3.new(0.3, 0.15, 0.3), CFrame.new(0, 0, 0), color, Enum.Material.Fabric, "Top", true)
		torsoPart(character, "JacketCollar", Vector3.new(torsoSize.X * 0.9, 0.25, 0.35), CFrame.new(0, torsoSize.Y / 2 + 0.05, 0), Color3.fromRGB(50, 45, 40), Enum.Material.Fabric, "Top", false)
	elseif item.Kind == "Tee" then
		torsoPart(character, "TeeBody", torsoSize + Vector3.new(thickness, 0, thickness) * 2, CFrame.new(0, 0, 0), color, Enum.Material.Cloth, "Top", true)
	end
end

local function applyBottom(character: Model, itemId: string)
	local item = ClothingDefinitions.get(itemId)
	if not item or item.Type ~= "Bottom" then
		return
	end
	clearTagged(character, "Bottom")

	local legNames = { "RightUpperLeg", "LeftUpperLeg", "Right Leg", "Left Leg" }
	local lowerLegNames = { "RightLowerLeg", "LeftLowerLeg" }
	local firstLeg = true

	for _, legName in ipairs(legNames) do
		local leg = findLimb(character, legName)
		if leg then
			if item.Kind == "Shorts" then
				-- shorts only cover upper legs, in R6 the whole leg is one part so shorten visually
				if legName:find("Upper") or legName:find("Leg") == 1 then
					local size = leg.Size
					torsoPart(character, legName .. "Shorts", size * Vector3.new(1.15, 0.55, 1.15), CFrame.new(0, size.Y * 0.2, 0), item.DefaultColor, Enum.Material.Fabric, "Bottom", firstLeg)
				end
			else
				torsoPart(character, legName .. "Pants", leg.Size + Vector3.new(0.14, 0, 0.14), CFrame.new(0, 0, 0), item.DefaultColor, Enum.Material.Fabric, "Bottom", firstLeg)
			end
			firstLeg = false
		end
	end
	if item.Kind ~= "Shorts" then
		for _, legName in ipairs(lowerLegNames) do
			local leg = findLimb(character, legName)
			if leg then
				torsoPart(character, legName .. "Pants", leg.Size + Vector3.new(0.14, 0, 0.14), CFrame.new(0, 0, 0), item.DefaultColor, Enum.Material.Fabric, "Bottom", false)
			end
		end
	end
end

local function applyAccessory(character: Model, itemId: string)
	local item = ClothingDefinitions.get(itemId)
	if not item or item.Type ~= "Accessory" or item.Kind == "Trainers" then
		return
	end
	local head = findLimb(character, "Head")
	local torso = findLimb(character, "UpperTorso") or findLimb(character, "Torso")

	if item.Kind == "Cap" and head then
		local crown = Instance.new("Part")
		crown.Name = "CapCrown"
		crown.Size = Vector3.new(1.3, 0.35, 1.3)
		crown.Color = item.DefaultColor
		crown.Material = Enum.Material.Fabric
		crown:SetAttribute("NeighboursPiece", "Acc_" .. itemId)
		crown.CFrame = head.CFrame * CFrame.new(0, 0.55, 0)
		weldTo(head, crown)
		local brim = Instance.new("Part")
		brim.Name = "CapBrim"
		brim.Size = Vector3.new(1.2, 0.08, 0.7)
		brim.Color = item.DefaultColor
		brim.Material = Enum.Material.Fabric
		brim:SetAttribute("NeighboursPiece", "Acc_" .. itemId)
		brim.CFrame = head.CFrame * CFrame.new(0, 0.42, -0.9)
		weldTo(head, brim)
	elseif item.Kind == "Chain" and torso then
		local chain = Instance.new("Part")
		chain.Name = "Chain"
		chain.Size = Vector3.new(0.9, 0.08, 0.08)
		chain.Color = item.DefaultColor
		chain.Material = Enum.Material.Neon
		chain:SetAttribute("NeighboursPiece", "Acc_" .. itemId)
		chain.CFrame = torso.CFrame * CFrame.new(0, torso.Size.Y * 0.3, -(torso.Size.Z / 2 + 0.06))
		weldTo(torso, chain)
		local pendant = Instance.new("Part")
		pendant.Name = "Pendant"
		pendant.Size = Vector3.new(0.2, 0.25, 0.05)
		pendant.Color = item.DefaultColor
		pendant.Material = Enum.Material.Neon
		pendant:SetAttribute("NeighboursPiece", "Acc_" .. itemId)
		pendant.CFrame = torso.CFrame * CFrame.new(0, torso.Size.Y * 0.12, -(torso.Size.Z / 2 + 0.06))
		weldTo(torso, pendant)
	elseif item.Kind == "Mask" and head then
		local mask = Instance.new("Part")
		mask.Name = "SkiMask"
		mask.Size = Vector3.new(1.05, 1.05, 1.05)
		mask.Color = item.DefaultColor
		mask.Material = Enum.Material.Fabric
		mask:SetAttribute("NeighboursPiece", "Acc_" .. itemId)
		mask.CFrame = head.CFrame
		weldTo(head, mask)
		-- eye hole so the face isn't fully covered
		local eyes = Instance.new("Part")
		eyes.Name = "MaskEyes"
		eyes.Size = Vector3.new(0.8, 0.18, 0.1)
		eyes.Color = Color3.fromRGB(35, 30, 28)
		eyes.Material = Enum.Material.SmoothPlastic
		eyes:SetAttribute("NeighboursPiece", "Acc_" .. itemId)
		eyes.CFrame = head.CFrame * CFrame.new(0, 0.1, -0.5)
		weldTo(head, eyes)
	end
end

local function applyTrainers(character: Model, itemId: string)
	local item = ClothingDefinitions.get(itemId)
	if not item or item.Kind ~= "Trainers" then
		return
	end
	clearTagged(character, "Trainers")

	local feet = { "RightFoot", "LeftFoot", "Right Leg", "Left Leg" }
	for _, footName in ipairs(feet) do
		local foot = findLimb(character, footName)
		if foot then
			local size = foot.Size
			local isR15 = footName:find("Foot") ~= nil
			local trainer = Instance.new("Part")
			trainer.Name = footName .. "Trainer"
			trainer.Size = isR15 and Vector3.new(size.X + 0.2, 0.35, size.Z + 0.25) or Vector3.new(size.X + 0.2, 0.4, size.Z + 0.1)
			trainer.Color = item.DefaultColor
			trainer.Material = Enum.Material.Rubber
			trainer:SetAttribute("NeighboursPiece", "Trainers")
			local offset = isR15 and CFrame.new(0, -size.Y / 2 + 0.1, 0.08) or CFrame.new(0, -size.Y / 2 + 0.2, 0)
			trainer.CFrame = foot.CFrame * offset
			weldTo(foot, trainer)
		end
	end
end

-- ================================================================ public API

function CharacterService.applyAppearance(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return
	end
	local appearance = profile.Appearance

	applySkin(character, appearance.Skin)
	applyHair(character, appearance.Hair, appearance.HairColor)
	if appearance.Top then
		applyTop(character, appearance.Top)
	end
	if appearance.Bottom then
		applyBottom(character, appearance.Bottom)
	end
	applyTrainers(character, "shoes_trainers")
	for _, accessoryId in ipairs(appearance.Accessories) do
		applyAccessory(character, accessoryId)
	end
end

local function ownsClothing(profile: any, itemId: string): boolean
	for _, id in ipairs(profile.OwnedClothing) do
		if id == itemId then
			return true
		end
	end
	return false
end

local function notify(player: Player, message: string, kind: string?)
	local hud = Remotes.getEvent("HUDState")
	if hud then
		hud:FireClient(player, "Notify", message, kind or "info")
	end
end

local function handleBuy(player: Player, itemId: any)
	if type(itemId) ~= "string" then
		return
	end
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return
	end
	local item = ClothingDefinitions.get(itemId)
	local hair = ClothingDefinitions.getHair(itemId)
	local price = item and item.Price or (hair and hair.Price)
	local name = item and item.Name or (hair and hair.Name)
	if not price or not name then
		return
	end
	if ownsClothing(profile, itemId) then
		notify(player, "You already own the " .. name, "info")
		return
	end
	if not DataServiceModule.tryRemoveCash(player, price) then
		notify(player, "Not enough cash", "error")
		return
	end
	table.insert(profile.OwnedClothing, itemId)
	DataServiceModule.markDirty(player)
	notify(player, "Bought the " .. name .. "!", "success")
end

-- Public purchase entry used by ShopService for the clothing store / barber
function CharacterService.handleBuyPublic(player: Player, itemId: string)
	handleBuy(player, itemId)
end

local function handleWear(player: Player, itemId: any)	if type(itemId) ~= "string" then
		return
	end
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return
	end
	local item = ClothingDefinitions.get(itemId)
	if not item then
		return
	end
	if not ownsClothing(profile, itemId) then
		notify(player, "Buy it from the clothing store first", "error")
		return
	end
	if item.Type == "Top" then
		profile.Appearance.Top = itemId
	elseif item.Type == "Bottom" then
		profile.Appearance.Bottom = itemId
	elseif item.Type == "Accessory" then
		-- toggle accessory
		for index, id in ipairs(profile.Appearance.Accessories) do
			if id == itemId then
				table.remove(profile.Appearance.Accessories, index)
				DataServiceModule.markDirty(player)
				CharacterService.applyAppearance(player)
				return
			end
		end
		table.insert(profile.Appearance.Accessories, itemId)
	end
	DataServiceModule.markDirty(player)
	CharacterService.applyAppearance(player)
end

local function handleHair(player: Player, hairId: any)
	if type(hairId) ~= "string" then
		return
	end
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return
	end
	if not ownsClothing(profile, hairId) then
		local hair = ClothingDefinitions.getHair(hairId)
		if not hair then
			return
		end
		notify(player, "Visit the barber and buy this haircut first", "error")
		return
	end
	profile.Appearance.Hair = hairId
	DataServiceModule.markDirty(player)
	CharacterService.applyAppearance(player)
end

local function handleHairColor(player: Player, index: any)
	if type(index) ~= "number" then
		return
	end
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return
	end
	profile.Appearance.HairColor = math.clamp(math.floor(index), 1, #ClothingDefinitions.HairColors)
	DataServiceModule.markDirty(player)
	CharacterService.applyAppearance(player)
end

local function handleSkin(player: Player, index: any)
	if type(index) ~= "number" then
		return
	end
	local profile = DataServiceModule.getProfile(player)
	if not profile then
		return
	end
	profile.Appearance.Skin = math.clamp(math.floor(index), 1, #ClothingDefinitions.SkinTones)
	DataServiceModule.markDirty(player)
	CharacterService.applyAppearance(player)
end

-- ================================================================ lifecycle

function CharacterService.wire(dataService: any, _services: {[string]: any})
	DataServiceModule = dataService
end

function CharacterService.start()
	CharacterRemote = Remotes.getEvent("CharacterCustom") :: RemoteEvent

	CharacterRemote.OnServerEvent:Connect(function(player, action, arg)
		if type(action) ~= "string" then
			return
		end
		if action == "Buy" then
			handleBuy(player, arg)
		elseif action == "Wear" then
			handleWear(player, arg)
		elseif action == "Hair" then
			handleHair(player, arg)
		elseif action == "HairColor" then
			handleHairColor(player, arg)
		elseif action == "Skin" then
			handleSkin(player, arg)
		end
	end)

	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			task.wait(0.6)
			DataServiceModule.onProfileLoaded(player, function()
				CharacterService.applyAppearance(player)
			end)
		end)
	end)
end

return CharacterService
