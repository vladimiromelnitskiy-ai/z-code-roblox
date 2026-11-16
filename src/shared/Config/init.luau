--!strict
-- Общая конфигурация: все числа проекта в одном месте (см. docs/mvp-design.md)

local Config = {}

Config.Game = {
	Name = "London Cabs",
	Version = "0.3.0",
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

	-- Светофоры (главные перекрёстки): X/Z позиции, Face — поворот в градусах
	TrafficLights = {
		{ X = 14, Z = -14, Face = 0 },
		{ X = -14, Z = 14, Face = 180 },
		{ X = 154, Z = -14, Face = 0 },
		{ X = 126, Z = 14, Face = 180 },
	},

	-- Зебры главного проспекта с маячками Белиша (координата Z)
	BelishaZebras = { -160, -20, 120 },

	-- Уличные указатели (названия — лондонские, часть — киноотсылки)
	StreetSigns = {
		{ X = 16, Z = -152, A = "Baker St", B = "Abbey Rd" },
		{ X = 16, Z = -12, A = "Kings Cross Rd", B = "Baker St" },
		{ X = 156, Z = -12, A = "Diagon Alley", B = "Kings Cross Rd" },
		{ X = -124, Z = -12, A = "Marylebone Rd", B = "Baker St" },
	},

	-- Припаркованные машины у обочин (Face — направление носа, градусы)
	ParkedCars = {
		{ X = 9, Z = -230, Face = 0 },
		{ X = -9, Z = -80, Face = 180 },
		{ X = 9, Z = 60, Face = 0 },
		{ X = -9, Z = 110, Face = 180 },
		{ X = -220, Z = -9, Face = 90 },
		{ X = -60, Z = 9, Face = 270 },
		{ X = 180, Z = -9, Face = 90 },
	},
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

	-- Варианты кэбов для меню найма
	Variants = {
		{
			Id = "classic",
			Name = "Классический кэб",
			Desc = "Настоящий лондонский чёрный кэб",
			Color = { 24, 24, 26 },
			MaxSpeed = 45,
		},
		{
			Id = "comfort",
			Name = "Кэб «Комфорт»",
			Desc = "Тёмно-синий, мягче ход, шире салон",
			Color = { 35, 48, 70 },
			MaxSpeed = 40,
		},
		{
			Id = "sport",
			Name = "Кэб «Спорт»",
			Desc = "Красный, быстрый, для лихачей",
			Color = { 150, 40, 40 },
			MaxSpeed = 55,
		},
	},
}

Config.NPC = {
	WalkSpeed = { 6, 8 },
	PauseChancePerSecond = 0.012, -- вероятность остановки «посмотреть по сторонам»
	PauseTime = { 1.5, 3.5 },

	-- Аксессуары и типажи (вероятности)
	PhoneChance = 0.18,
	UmbrellaChance = 0.16,
	BagChance = 0.22,
	JoggerChance = 0.08,

	-- Маршруты-петли (точки на тротуарах, Y игнорируется)
	Loops = {
		{ Vector3.new(15, 0, -125), Vector3.new(125, 0, -125), Vector3.new(125, 0, -15), Vector3.new(15, 0, -15) },
		{ Vector3.new(-125, 0, -125), Vector3.new(-15, 0, -125), Vector3.new(-15, 0, -15), Vector3.new(-125, 0, -15) },
		{ Vector3.new(155, 0, 80), Vector3.new(335, 0, 80), Vector3.new(335, 0, 125), Vector3.new(155, 0, 125) },
		-- Большая петля через зебры: переходит главный проспект по переходам
		{
			Vector3.new(15, 0, -125),
			Vector3.new(125, 0, -125),
			Vector3.new(125, 0, -20),
			Vector3.new(15, 0, -20),
			Vector3.new(-15, 0, -20),
			Vector3.new(-125, 0, -20),
			Vector3.new(-125, 0, -125),
			Vector3.new(-15, 0, -125),
			Vector3.new(-15, 0, -160),
			Vector3.new(15, 0, -160),
		},
	},
	-- Туда-обратно
	PingPong = {
		{ Vector3.new(15, 0, 20), Vector3.new(15, 0, 175) },
		{ Vector3.new(-15, 0, 20), Vector3.new(-15, 0, 175) },
	},

	PerLoop = 2,
	PerPingPong = 2,

	-- Сидящие на лавках (поза сидя; yaw — куда смотрит сидящий)
	Sitters = {
		{ Vector3.new(45, 1.15, -200), 0 },
		{ Vector3.new(105, 1.15, -200), 0 },
		{ Vector3.new(132, 1.15, -212), 270 },
		{ Vector3.new(288, 1.15, -157), 270 },
		{ Vector3.new(310, 1.15, -133), 180 },
	},

	-- Пары, разговаривающие лицом к лицу
	TalkPairs = {
		{ Vector3.new(60, 0, -206), Vector3.new(63, 0, -208) },
		{ Vector3.new(88, 0, -192), Vector3.new(85, 0, -189) },
	},

	-- Очередь на остановке (смотрят на дорогу)
	BusQueue = {
		{ Vector3.new(17, 0, -206), 270 },
		{ Vector3.new(17, 0, -210), 270 },
		{ Vector3.new(31, 0, -16), 0 },
	},

	-- Выгульщики собак (гуляют по своим линиям)
	DogWalkers = {
		{ Vector3.new(15, 0, 40), Vector3.new(15, 0, 160) },
		{ Vector3.new(-15, 0, 60), Vector3.new(-15, 0, 170) },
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
	-- Точка игрока перед стойкой (лицом к работодателю)
	StandPoint = Vector3.new(44, 0.4, -306.5),

	Lines = {
		{ Text = "Добро пожаловать в TAXI COMPANY! Ты по объявлению?", Hold = 2.8 },
		{
			Text = "Отлично. Права при тебе? Ну и славно, бумаги потом.",
			Hold = 2.8,
		},
		{
			Text = "У нас клиенты звонят каждые пять минут — водителей не хватает.",
			Hold = 3.0,
		},
		{
			Text = "Выбирай кэб на стоянке: классика, комфорт или спорт.",
			Hold = 3.0,
		},
		{ Text = "Только полегче на мосту — он у нас один!", Hold = 2.6 },
	},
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
