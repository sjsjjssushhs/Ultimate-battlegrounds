--!strict
-- NEIGHBOURS // Clothing Definitions
-- ModuleScript named "ClothingDefinitions" inside ReplicatedStorage > NeighboursShared (Folder)
-- Clothing and hair are built procedurally (parts/accessories), so everything is colourable
-- and needs no template image assets.

local ClothingDefinitions = {}

export type ClothingItem = {
	Id: string,
	Name: string,
	Type: string, -- "Top" | "Bottom" | "Accessory"
	Price: number,
	Description: string,
	-- procedural recipe, consumed by CharacterService
	Kind: string, -- "Hoodie" | "Tracksuit" | "Tee" | "Jacket" | "Trainers" | "Cap" | "Chain" | "Mask" | "Pants" | "Shorts"
	DefaultColor: Color3,
}

local Clothing: {[string]: ClothingItem} = {}

local function register(item: ClothingItem)
	Clothing[item.Id] = item
end

register({ Id = "top_blackhoodie", Name = "Black Hoodie", Type = "Top", Price = 120, Description = "Standard issue street armour.", Kind = "Hoodie", DefaultColor = Color3.fromRGB(28, 28, 32) })
register({ Id = "top_redhoodie", Name = "Blood Hoodie", Type = "Top", Price = 140, Description = "Be seen. Or don't.", Kind = "Hoodie", DefaultColor = Color3.fromRGB(160, 34, 34) })
register({ Id = "top_whitehoodie", Name = "Clean Hoodie", Type = "Top", Price = 140, Description = "Crisp white, hard to keep clean.", Kind = "Hoodie", DefaultColor = Color3.fromRGB(235, 235, 238) })
register({ Id = "top_tracksuit", Name = "Track Top", Type = "Top", Price = 180, Description = "Full tracksuit energy.", Kind = "Tracksuit", DefaultColor = Color3.fromRGB(30, 80, 170) })
register({ Id = "top_jacket", Name = "Bomber Jacket", Type = "Top", Price = 320, Description = "Heavy bomber with a warm collar.", Kind = "Jacket", DefaultColor = Color3.fromRGB(70, 60, 50) })
register({ Id = "top_tee", Name = "Plain Tee", Type = "Top", Price = 40, Description = "Simple cotton tee.", Kind = "Tee", DefaultColor = Color3.fromRGB(220, 220, 225) })
register({ Id = "bottom_tracksuit", Name = "Track Bottoms", Type = "Bottom", Price = 120, Description = "Matching track bottoms.", Kind = "Pants", DefaultColor = Color3.fromRGB(30, 80, 170) })
register({ Id = "bottom_jeans", Name = "Dark Jeans", Type = "Bottom", Price = 90, Description = "Straight-leg denim.", Kind = "Pants", DefaultColor = Color3.fromRGB(40, 45, 60) })
register({ Id = "bottom_cargo", Name = "Cargo Pants", Type = "Bottom", Price = 130, Description = "Pockets for days.", Kind = "Pants", DefaultColor = Color3.fromRGB(90, 85, 70) })
register({ Id = "bottom_shorts", Name = "Court Shorts", Type = "Bottom", Price = 60, Description = "Show off the calves.", Kind = "Shorts", DefaultColor = Color3.fromRGB(35, 35, 40) })
register({ Id = "shoes_trainers", Name = "Crisp Trainers", Type = "Accessory", Price = 220, Description = "Fresh out the box.", Kind = "Trainers", DefaultColor = Color3.fromRGB(245, 245, 248) })
register({ Id = "acc_cap", Name = "Snapback", Type = "Accessory", Price = 90, Description = "Worn straight, obviously.", Kind = "Cap", DefaultColor = Color3.fromRGB(25, 25, 28) })
register({ Id = "acc_chain", Name = "Gold Chain", Type = "Accessory", Price = 750, Description = "Heavy is the neck that wears the crown.", Kind = "Chain", DefaultColor = Color3.fromRGB(212, 175, 55) })
register({ Id = "acc_mask", Name = "Ski Mask", Type = "Accessory", Price = 150, Description = "It's cold out. That's all.", Kind = "Mask", DefaultColor = Color3.fromRGB(20, 20, 22) })

-- Barber options
ClothingDefinitions.Hairstyles = {
	{ Id = "hair_buzz", Name = "Buzz Cut", Price = 30 },
	{ Id = "hair_afro", Name = "Afro", Price = 60 },
	{ Id = "hair_fade", Name = "Waves + Fade", Price = 80 },
	{ Id = "hair_dreads", Name = "Dreads", Price = 100 },
	{ Id = "hair_bald", Name = "Clean Shave", Price = 10 },
}

ClothingDefinitions.HairColors = {
	{ Name = "Black", Color = Color3.fromRGB(25, 20, 18) },
	{ Name = "Dark Brown", Color = Color3.fromRGB(60, 42, 30) },
	{ Name = "Blonde", Color = Color3.fromRGB(220, 190, 120) },
	{ Name = "Ginger", Color = Color3.fromRGB(180, 90, 40) },
	{ Name = "Grey", Color = Color3.fromRGB(160, 160, 165) },
	{ Name = "Blue", Color = Color3.fromRGB(50, 110, 220) },
	{ Name = "Red", Color = Color3.fromRGB(200, 50, 50) },
	{ Name = "Green", Color = Color3.fromRGB(60, 180, 90) },
}

ClothingDefinitions.SkinTones = {
	{ Name = "Porcelain", Color = Color3.fromRGB(255, 226, 205) },
	{ Name = "Light", Color = Color3.fromRGB(238, 205, 178) },
	{ Name = "Tan", Color = Color3.fromRGB(210, 170, 130) },
	{ Name = "Brown", Color = Color3.fromRGB(160, 115, 80) },
	{ Name = "Deep", Color = Color3.fromRGB(110, 75, 50) },
	{ Name = "Ebony", Color = Color3.fromRGB(70, 48, 34) },
}

function ClothingDefinitions.get(id: string): ClothingItem?
	return Clothing[id]
end

function ClothingDefinitions.getAll(): {ClothingItem}
	local list: {ClothingItem} = {}
	for _, item in pairs(Clothing) do
		table.insert(list, item)
	end
	table.sort(list, function(a, b) return a.Price < b.Price end)
	return list
end

function ClothingDefinitions.getHair(id: string): (any?)
	for _, hair in ipairs(ClothingDefinitions.Hairstyles) do
		if hair.Id == id then
			return hair
		end
	end
	return nil
end

return ClothingDefinitions
