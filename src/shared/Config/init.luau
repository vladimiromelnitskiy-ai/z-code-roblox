--!strict
-- Общая конфигурация: все числа проекта в одном месте (см. docs/mvp-design.md)

local Config = {}

Config.Game = {
	Name = "London Cabs",
	Version = "0.2.0",
}

Config.City = {
	MapSize = 700, -- карта 700×700 studs, центр в (0, 0)
	RoadWidth = 24,

	-- Река делит карту: север — основной город, юг — южный берег
	River = { Near = 190, Far = 250 },
	BridgeX = 0,
	BridgeWidth = 30,

	-- Дороги сеткой в северной части
	VerticalRoadsX = { -280, -140, 0, 140, 280 },
	HorizontalRoadsZ = { -280, -140, 0, 140 },

	-- Районы (прямоугольники по X/Z)
	Districts = {
		Business = { X0 = -350, X1 = -60, Z0 = -350, Z1 = -140 }, -- деловой, спавн
		Center = { X0 = -60, X1 = 210, Z0 = -350, Z1 = -40 }, -- площадь, ратуша
		Park = { X0 = 210, X1 = 350, Z0 = -350, Z1 = -40 },
		Residential = { X0 = -350, X1 = -60, Z0 = -140, Z1 = 190 }, -- дома, этап 3
		OldTown = { X0 = -60, X1 = 350, Z0 = -40, Z1 = 190 },
		SouthBank = { X0 = -350, X1 = 350, Z0 = 250, Z1 = 350 }, -- колесо обозрения
	},

	Spawn = Vector3.new(20, 1, -318),
}

Config.Depot = {
	BuildingCenter = Vector3.new(44, 0, -306), -- здание таксопарка
	BuildingSize = Vector3.new(36, 10, 24), -- ширина × высота стен × глубина
	DoorGap = 10, -- ширина входа (южная стена)

	Desk = Vector3.new(44, 0, -310), -- стойка регистрации
	Clerk = Vector3.new(44, 0, -313.5), -- администратор за стойкой

	Parking = {
		Center = Vector3.new(94, 0, -306),
		Size = Vector3.new(62, 26),
		SpotX = { 72, 87, 102, 117 }, -- места парковки кэбов, z = -306
		SpotZ = -306,
	},
}

Config.Cab = {
	MaxSpeed = 45,
	Torque = 20000,
	TurnSpeed = 30,
}

Config.NPC = {
	WalkSpeed = { 6, 8 }, -- диапазон скорости пешеходов

	-- Маршруты-петли (точки на тротуарах, Y игнорируется)
	Loops = {
		{ Vector3.new(15, 0, -125), Vector3.new(125, 0, -125), Vector3.new(125, 0, -15), Vector3.new(15, 0, -15) },
		{ Vector3.new(-125, 0, -125), Vector3.new(-15, 0, -125), Vector3.new(-15, 0, -15), Vector3.new(-125, 0, -15) },
		{ Vector3.new(155, 0, 80), Vector3.new(335, 0, 80), Vector3.new(335, 0, 125), Vector3.new(155, 0, 125) },
	},
	-- Туда-обратно
	PingPong = {
		{ Vector3.new(15, 0, 20), Vector3.new(15, 0, 175) },
		{ Vector3.new(-15, 0, 20), Vector3.new(-15, 0, 175) },
	},

	PerLoop = 4, -- пешеходов на каждую петлю
	PerPingPong = 3,

	IdleSpots = { -- зеваки на площади
		Vector3.new(60, 0, -240),
		Vector3.new(90, 0, -240),
		Vector3.new(58, 0, -228),
		Vector3.new(92, 0, -228),
		Vector3.new(75, 0, -262),
		Vector3.new(75, 0, -222),
	},
}

Config.Buses = {
	Speed = 20,
	Routes = {
		{ Axis = "Z", Offset = -4, From = -320, To = 170 }, -- главная дорога, северная полоса
		{ Axis = "Z", Offset = 4, From = 320, To = -170 },
		{ Axis = "X", Offset = 4, From = -320, To = 320 }, -- дорога z=0
	},
}

Config.Cutscene = {
	Duration = 4.5, -- секунды катсцены найма
	Message = "ВЫ ПРИНЯТЫ! 🚕\nВаш кэб ждёт на стоянке",
}

Config.Economy = {
	StartMoney = 100,
	CurrencySymbol = "£",

	Taxi = {
		BaseFare = 5,
		PerStud = 0.02, -- 2 £ за 100 studs
		SmoothBonus = 0.25, -- +25% за поездку без столкновений
		CrashPenalty = 0.5, -- -50% при сильном ДТП
	},

	Houses = {
		{ Name = "Студия над магазином", Price = 500 },
		{ Name = "Дом с двориком", Price = 1500 },
		{ Name = "Таунхаус у парка", Price = 4000 },
	},

	Cars = {
		{ Name = "Хэтчбек", Price = 800 },
		{ Name = "Кабриолет", Price = 2500 },
		{ Name = "Спорткар", Price = 6000 },
	},
}

Config.DayNight = {
	CycleMinutes = 12, -- полный цикл суток
	DayFraction = 7 / 12, -- доля светлого времени
}

Config.Weather = {
	States = { "Clear", "Fog", "Rain" },
	ChangeEverySeconds = { 120, 240 },
}

return Config
