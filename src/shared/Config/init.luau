--!strict
-- Общая конфигурация: все числа проекта в одном месте (см. docs/mvp-design.md)

local Config = {}

Config.Game = {
	Name = "London Cabs",
	Version = "0.1.0",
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
	TaxiHQ = Vector3.new(44, 0, -306), -- площадка стоянки кэбов (логика — этап 2)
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
