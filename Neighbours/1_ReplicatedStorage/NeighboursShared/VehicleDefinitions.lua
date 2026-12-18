--!strict
-- NEIGHBOURS // Vehicle Definitions
-- ModuleScript named "VehicleDefinitions" inside ReplicatedStorage > NeighboursShared (Folder)
-- Every vehicle is built procedurally by VehicleService from its recipe: no external models,
-- fully functional raycast-suspension chassis, server-validated ownership.

local VehicleDefinitions = {}

export type Vehicle = {
	Id: string,
	Name: string,
	Class: string, -- "Supercar" | "Luxury"
	Price: number,
	Description: string,
	DefaultColor: Color3,

	-- performance
	TopSpeed: number, -- studs/sec
	Acceleration: number, -- studs/sec^2
	BrakeForce: number,
	Handling: number, -- steering responsiveness multiplier
	SuspensionStiffness: number,
	RideHeight: number,

	-- body recipe (studs)
	Length: number,
	Width: number,
	Height: number,
	Style: "Supercar" | "Luxury" | "SUV",
	WheelRadius: number,
	SeatCount: number,
}

local Vehicles: {[string]: Vehicle} = {}

local function register(vehicle: Vehicle)
	Vehicles[vehicle.Id] = vehicle
end

---------------------------------------------------------------- SUPERCARS
register({
	Id = "chiron", Name = "Blanc Chiron", Class = "Supercar", Price = 1850000,
	Description = "Quad-turbo hypercar. The fastest thing in the city, full stop.",
	DefaultColor = Color3.fromRGB(45, 105, 198),
	TopSpeed = 165, Acceleration = 62, BrakeForce = 130, Handling = 1.15,
	SuspensionStiffness = 26000, RideHeight = 1.5,
	Length = 9.2, Width = 4.4, Height = 2.6, Style = "Supercar",
	WheelRadius = 1.15, SeatCount = 2,
})

register({
	Id = "aventador", Name = "Toro Aventar", Class = "Supercar", Price = 1250000,
	Description = "Naturally-aspirated V12 wedge. Aggressive, loud, unforgettable.",
	DefaultColor = Color3.fromRGB(196, 40, 40),
	TopSpeed = 150, Acceleration = 58, BrakeForce = 120, Handling = 1.2,
	SuspensionStiffness = 24000, RideHeight = 1.4,
	Length = 9.0, Width = 4.4, Height = 2.5, Style = "Supercar",
	WheelRadius = 1.15, SeatCount = 2,
})

register({
	Id = "f488", Name = "Rosso 488", Class = "Supercar", Price = 980000,
	Description = "Twin-turbo mid-engine beauty. Balanced, playful, quick.",
	DefaultColor = Color3.fromRGB(206, 32, 41),
	TopSpeed = 142, Acceleration = 55, BrakeForce = 115, Handling = 1.25,
	SuspensionStiffness = 23000, RideHeight = 1.4,
	Length = 8.8, Width = 4.3, Height = 2.5, Style = "Supercar",
	WheelRadius = 1.1, SeatCount = 2,
})

register({
	Id = "m720", Name = "Veloce 720", Class = "Supercar", Price = 1020000,
	Description = "Lightweight dihedral-door supercar. Gin-sharp turn-in.",
	DefaultColor = Color3.fromRGB(240, 127, 18),
	TopSpeed = 148, Acceleration = 57, BrakeForce = 118, Handling = 1.3,
	SuspensionStiffness = 24000, RideHeight = 1.35,
	Length = 8.9, Width = 4.3, Height = 2.45, Style = "Supercar",
	WheelRadius = 1.1, SeatCount = 2,
})

register({
	Id = "jesko", Name = "Jesko Apex", Class = "Supercar", Price = 2400000,
	Description = "Top shelf. If you own this, everyone in the dealership knows your name.",
	DefaultColor = Color3.fromRGB(240, 240, 245),
	TopSpeed = 175, Acceleration = 66, BrakeForce = 135, Handling = 1.18,
	SuspensionStiffness = 28000, RideHeight = 1.5,
	Length = 9.4, Width = 4.5, Height = 2.6, Style = "Supercar",
	WheelRadius = 1.2, SeatCount = 2,
})

---------------------------------------------------------------- LUXURY
register({
	Id = "cullinan", Name = "Regent Cullan", Class = "Luxury", Price = 890000,
	Description = "Palace on wheels. Whisper-quiet, absurdly heavy, utterly commanding.",
	DefaultColor = Color3.fromRGB(20, 20, 24),
	TopSpeed = 118, Acceleration = 38, BrakeForce = 105, Handling = 0.85,
	SuspensionStiffness = 18000, RideHeight = 2.2,
	Length = 10.4, Width = 4.8, Height = 3.6, Style = "SUV",
	WheelRadius = 1.4, SeatCount = 4,
})

register({
	Id = "gwagon", Name = "Boxen G", Class = "Luxury", Price = 640000,
	Description = "Squared-off luxury off-roader. Goes anywhere, parks badly.",
	DefaultColor = Color3.fromRGB(25, 25, 28),
	TopSpeed = 112, Acceleration = 40, BrakeForce = 100, Handling = 0.9,
	SuspensionStiffness = 19000, RideHeight = 2.3,
	Length = 9.8, Width = 4.7, Height = 3.7, Style = "SUV",
	WheelRadius = 1.4, SeatCount = 4,
})

register({
	Id = "m4", Name = "Coupe M4x", Class = "Luxury", Price = 380000,
	Description = "Track-bred German coupe. The sensible fast option.",
	DefaultColor = Color3.fromRGB(28, 90, 170),
	TopSpeed = 128, Acceleration = 46, BrakeForce = 110, Handling = 1.1,
	SuspensionStiffness = 21000, RideHeight = 1.6,
	Length = 9.0, Width = 4.3, Height = 2.7, Style = "Luxury",
	WheelRadius = 1.2, SeatCount = 4,
})

register({
	Id = "p911", Name = "Neunelfer", Class = "Luxury", Price = 520000,
	Description = "Rear-engine icon. Precision instrument with a luxurious cabin.",
	DefaultColor = Color3.fromRGB(230, 230, 235),
	TopSpeed = 134, Acceleration = 50, BrakeForce = 112, Handling = 1.28,
	SuspensionStiffness = 22000, RideHeight = 1.5,
	Length = 8.8, Width = 4.2, Height = 2.6, Style = "Luxury",
	WheelRadius = 1.15, SeatCount = 2,
})

register({
	Id = "charger", Name = "Cinder Charge", Class = "Luxury", Price = 260000,
	Description = "American muscle. Loud, tire-shredding, gloriously straight-line fast.",
	DefaultColor = Color3.fromRGB(35, 35, 40),
	TopSpeed = 124, Acceleration = 48, BrakeForce = 100, Handling = 0.95,
	SuspensionStiffness = 20000, RideHeight = 1.7,
	Length = 9.6, Width = 4.5, Height = 2.8, Style = "Luxury",
	WheelRadius = 1.25, SeatCount = 4,
})

register({
	Id = "beater", Name = "Rustbucket", Class = "Luxury", Price = 8500,
	Description = "Everyone starts somewhere. It drives. Mostly.",
	DefaultColor = Color3.fromRGB(112, 100, 80),
	TopSpeed = 88, Acceleration = 30, BrakeForce = 85, Handling = 0.9,
	SuspensionStiffness = 16000, RideHeight = 1.9,
	Length = 9.2, Width = 4.4, Height = 2.9, Style = "Luxury",
	WheelRadius = 1.2, SeatCount = 4,
})

function VehicleDefinitions.get(id: string): Vehicle?
	return Vehicles[id]
end

function VehicleDefinitions.getAll(): {Vehicle}
	local list: {Vehicle} = {}
	for _, vehicle in pairs(Vehicles) do
		table.insert(list, vehicle)
	end
	table.sort(list, function(a, b)
		if a.Class == b.Class then
			return a.Price < b.Price
		end
		return a.Class < b.Class
	end)
	return list
end

return VehicleDefinitions
