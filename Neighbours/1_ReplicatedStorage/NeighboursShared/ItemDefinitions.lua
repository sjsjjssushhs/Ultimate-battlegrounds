--!strict
-- NEIGHBOURS // Item Definitions
-- ModuleScript named "ItemDefinitions" inside ReplicatedStorage > NeighboursShared (Folder)

local ItemDefinitions = {}

export type Item = {
	Id: string,
	Name: string,
	Type: string, -- "Consumable" | "Armour" | "Ammo" | "Generic"
	Price: number,
	Description: string,
	Icon: string, -- emoji used by the inventory UI
	Heal: number?,
	Armour: number?,
	AmmoAmount: number?,
	Stackable: boolean,
}

local Items: {[string]: Item} = {}

local function register(item: Item)
	Items[item.Id] = item
end

register({ Id = "burger", Name = "Block Burger", Type = "Consumable", Price = 15, Description = "Restores 25 health.", Icon = "🍔", Heal = 25, Stackable = true })
register({ Id = "chicken", Name = "Fried Box", Type = "Consumable", Price = 22, Description = "Restores 40 health.", Icon = "🍗", Heal = 40, Stackable = true })
register({ Id = "energy", Name = "Voltage Can", Type = "Consumable", Price = 30, Description = "Restores 65 health over a few seconds.", Icon = "🥫", Heal = 65, Stackable = true })
register({ Id = "armour_vest", Name = "Armour Vest", Type = "Armour", Price = 450, Description = "Absorbs 50 damage before breaking.", Icon = "🦺", Armour = 50, Stackable = false })
register({ Id = "armour_heavy", Name = "Heavy Plating", Type = "Armour", Price = 1100, Description = "Absorbs 100 damage before breaking.", Icon = "🛡️", Armour = 100, Stackable = false })
register({ Id = "ammo_light", Name = "Light Ammo Box", Type = "Ammo", Price = 180, Description = "Refills 60 rounds for pistols, SMGs and rifles.", Icon = "🧰", AmmoAmount = 60, Stackable = true })
register({ Id = "ammo_shell", Name = "Shell Box", Type = "Ammo", Price = 240, Description = "Refills 24 shotgun shells.", Icon = "🧨", AmmoAmount = 24, Stackable = true })
register({ Id = "phone", Name = "Burner Phone", Type = "Generic", Price = 75, Description = "A cheap phone. Feels important to own.", Icon = "📱", Stackable = false })
register({ Id = "spray", Name = "Spray Can", Type = "Generic", Price = 40, Description = "For marking territory. Or art.", Icon = "🎨", Stackable = true })
register({ Id = "lockpick", Name = "Slim Jim", Type = "Generic", Price = 200, Description = "Definitely just a car tool.", Icon = "🗝️", Stackable = false })

function ItemDefinitions.get(id: string): Item?
	return Items[id]
end

function ItemDefinitions.getAll(): {Item}
	local list: {Item} = {}
	for _, item in pairs(Items) do
		table.insert(list, item)
	end
	table.sort(list, function(a, b) return a.Price < b.Price end)
	return list
end

return ItemDefinitions
