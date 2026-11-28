--!strict
-- Общая конфигурация: все числа проекта в одном месте (см. docs/mvp-design.md)

local Config = {}

Config.Game = {
	Name = "London Cabs",
	Version = "0.3.0",
}

-- Масштаб к фигурке R15: с волосами около 6 стадов, плечо около 4,5.
-- Этаж вдвое выше головы. Дверь выше макушки. Новые дома берут числа отсюда.
Config.Human = {
	Height = 6,
	Storey = 12,
	DoorHeight = 8,
	DoorWidth = 4.5,
	LampHeight = 16,
	BoothHeight = 9,
}

Config.City = {
	MapSize = 700, -- карта 700×700 studs, центр в (0, 0)
	RoadWidth = 24,
	-- Квадрат перекрёстка без бордюра: машина и игрок не цепляют угол
	IntersectionClear = 22,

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

	-- Площадка мини-этапа 1, в деловом районе. Не на крыше и не в стене.
	Spawn = Vector3.new(20, 1, -318),
	TaxiHQ = Vector3.new(44, 0, -306), -- асфальт стоянки, без здания

	-- Светофоры ставятся на каждом перекрёстке сетки, снаружи кармана.

	-- Зебры главного проспекта с маячками Белиша (координата Z)
	BelishaZebras = { -160, -20, 120 },

	-- Уличные указатели (названия — лондонские, часть — киноотсылки)
	StreetSigns = {
		{ X = 16, Z = -168, A = "Baker St", B = "Abbey Rd" },
		{ X = 16, Z = -12, A = "Kings Cross Rd", B = "Baker St" },
		{ X = 156, Z = -12, A = "Diagon Alley", B = "Kings Cross Rd" },
		{ X = -124, Z = -12, A = "Marylebone Rd", B = "Baker St" },
	},

	-- Припаркованные машины у обочины, не в полосе (Face — направление носа, градусы)
	ParkedCars = {
		{ X = 20, Z = -230, Face = 0 },
		{ X = -16, Z = -80, Face = 180 },
		{ X = 16, Z = 60, Face = 0 },
		{ X = -16, Z = 110, Face = 180 },
		{ X = -220, Z = -16, Face = 90 },
		{ X = -60, Z = 16, Face = 270 },
		{ X = 180, Z = -16, Face = 90 },
		{ X = 20, Z = -220, Face = 0 },
		{ X = -20, Z = -220, Face = 180 },
		{ X = 20, Z = -100, Face = 0 },
		{ X = -20, Z = 50, Face = 180 },
		{ X = 20, Z = 100, Face = 0 },
		{ X = -20, Z = -50, Face = 180 },
		{ X = 172, Z = -24, Face = 90 },
		{ X = -172, Z = 24, Face = 270 },
		{ X = 20, Z = -255, Face = 0 },
		{ X = 90, Z = -24, Face = 90 },
		{ X = -20, Z = -100, Face = 180 },
		{ X = 20, Z = 30, Face = 0 },
		{ X = -168, Z = -80, Face = 180 },
		{ X = 168, Z = -80, Face = 0 },
		{ X = -168, Z = 70, Face = 180 },
		{ X = 168, Z = 70, Face = 0 },
		{ X = 210, Z = -60, Face = 0 },
		{ X = -210, Z = -60, Face = 180 },
		{ X = 210, Z = 50, Face = 0 },
		{ X = -210, Z = 50, Face = 180 },
	},
}

Config.Depot = {
	BuildingCenter = Vector3.new(44, 0, -322), -- здание таксопарка, севернее дороги
	BuildingSize = Vector3.new(40, 12, 18), -- ширина × высота стен × глубина
	DoorGap = 8, -- ширина входа (южная стена)

	Desk = Vector3.new(44, 0, -326.4), -- стойка у северной стены
	Clerk = Vector3.new(44, 0, -329), -- администратор за стойкой

	Parking = {
		-- Сбоку от здания, целиком вне стен и вне проезжей части. Нос кэба на юг.
		Center = Vector3.new(97, 0, -322),
		Size = Vector3.new(52, 24),
		SpotX = { 76, 90, 104, 118 },
		SpotZ = -322,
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
		{ Vector3.new(18, 0, -110), Vector3.new(110, 0, -110), Vector3.new(110, 0, -24), Vector3.new(18, 0, -24) },
		{ Vector3.new(-110, 0, -110), Vector3.new(-18, 0, -110), Vector3.new(-18, 0, -24), Vector3.new(-110, 0, -24) },
		{ Vector3.new(162, 0, 80), Vector3.new(320, 0, 80), Vector3.new(320, 0, 110), Vector3.new(162, 0, 110) },
		{ Vector3.new(22, 0, -255), Vector3.new(22, 0, -200), Vector3.new(90, 0, -200), Vector3.new(90, 0, -255) },
		{ Vector3.new(158, 0, -110), Vector3.new(240, 0, -110), Vector3.new(240, 0, -40), Vector3.new(158, 0, -40) },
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
		{ Vector3.new(300, 0, -100), Vector3.new(300, 0, -40) },
	},

	PerLoop = 4,
	PerPingPong = 3,

	-- Сидящие на лавках (поза сидя; yaw — куда смотрит сидящий)
	Sitters = {
		{ Vector3.new(45, 1.15, -200), 0 },
		{ Vector3.new(105, 1.15, -200), 0 },
		{ Vector3.new(132, 1.15, -212), 270 },
		{ Vector3.new(288, 1.15, -157), 270 },
		{ Vector3.new(310, 1.15, -133), 180 },
		{ Vector3.new(70, 1.15, -164), 180 },
		{ Vector3.new(158, 1.15, -80), 90 },
		{ Vector3.new(-158, 1.15, -60), 270 },
	},

	-- Пары, разговаривающие лицом к лицу
	TalkPairs = {
		{ Vector3.new(60, 0, -206), Vector3.new(63, 0, -208) },
		{ Vector3.new(88, 0, -192), Vector3.new(85, 0, -189) },
		{ Vector3.new(158, 0, -70), Vector3.new(162, 0, -70) },
		{ Vector3.new(-200, 0, -60), Vector3.new(-196, 0, -63) },
		{ Vector3.new(206, 0, -168), Vector3.new(210, 0, -166) },
	},

	-- Очередь на остановке (смотрят на дорогу)
	BusQueue = {
		{ Vector3.new(17, 0, -206), 270 },
		{ Vector3.new(17, 0, -210), 270 },
		{ Vector3.new(31, 0, -16), 0 },
		{ Vector3.new(-16, 0, 96), 90 },
		{ Vector3.new(-28, 0, 56), 0 },
	},

	-- Выгульщики собак (гуляют по своим линиям)
	DogWalkers = {
		{ Vector3.new(15, 0, 40), Vector3.new(15, 0, 160) },
		{ Vector3.new(-15, 0, 60), Vector3.new(-15, 0, 170) },
		{ Vector3.new(240, 0, -100), Vector3.new(240, 0, -40) },
	},

	-- Случайные реплики прохожих. Игрок выбирает один из двух коротких ответов.
	Chat = {
		{ Line = "Сегодня хорошая погода, не правда ли?", Replies = { "согласен", "и вправду" } },
		{ Line = "Вы не видели, который час?", Replies = { "без понятия", "скоро вечер" } },
		{ Line = "Тут всегда так людно.", Replies = { "привыкнешь", "мне нравится" } },
		{ Line = "Осторожнее на мосту, он один.", Replies = { "спасибо", "учту" } },
		{ Line = "Этот чёрный кэб служебный?", Replies = { "да, таксопарк", "красивый" } },
		{ Line = "Кофе на углу ещё открыт?", Replies = { "вроде да", "не знаю" } },
		{ Line = "Ветер сегодня злой.", Replies = { "куртку надел", "терпимо" } },
		{ Line = "Вы местный?", Replies = { "недавно тут", "живу рядом" } },
		{ Line = "Музыка из окна слишком громкая.", Replies = { "мне нравится", "можно тише" } },
		{ Line = "Автобус опять опаздывает.", Replies = { "как всегда", "пройдусь пешком" } },
		{ Line = "Хорошие кроссовки.", Replies = { "спасибо", "уже старые" } },
		{ Line = "Не подскажете, как к парку?", Replies = { "прямо и направо", "я сам ищу" } },
		{ Line = "Вечер тёплый, редко так.", Replies = { "согласен", "гулять самое то" } },
		{ Line = "Плитка скользкая, смотрите под ноги.", Replies = { "вижу", "спасибо" } },
		{ Line = "Вы на смене или просто гуляете?", Replies = { "скоро смена", "гуляю" } },
		{ Line = "Город сегодня какой-то свой.", Replies = { "и вправду", "красиво" } },
		{ Line = "На набережной сейчас тихо.", Replies = { "зайду", "люблю шум" } },
		{ Line = "Фонари уже зажгли.", Replies = { "рано ещё", "уютно" } },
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
	StandPoint = Vector3.new(44, 3, -323),

	Lines = {
		{ Text = "Добро пожаловать в The Black Cab. На смену нужен водитель.", Hold = 2.8 },
		{ Text = "Посадка — 5 фунтов, плюс 2 фунта за каждые 100 стадов до адреса.", Hold = 3.2 },
		{ Text = "Без ударов — надбавка 25%. Сильный удар срежет оплату вдвое.", Hold = 3.2 },
		{ Text = "В кэбе на экране точка подачи, потом адрес. Кэб служебный.", Hold = 3.2 },
		{ Text = "Полегче на мосту — он у нас один.", Hold = 2.6 },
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

	Repair = 25,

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

-- Одна поездка за смену. Дистанция — прямая между подачей и адресом.
Config.Job = {
	StopRadius = 22,
	StopSpeed = 8,
	BoardSeconds = 1,
	ScrapeSpeed = 10,
	CrashSpeed = 28,
	Routes = {
		{
			Pickup = Vector3.new(22, 0, -250),
			Dropoff = Vector3.new(-15, 0, 300),
		},
		{
			Pickup = Vector3.new(-118, 0, -70),
			Dropoff = Vector3.new(155, 0, 80),
		},
		{
			Pickup = Vector3.new(118, 0, -200),
			Dropoff = Vector3.new(-155, 0, 70),
		},
	},
}

-- Короткие поручения у прохожих. Старт — E у NPC, сдача — E у точки. Меню нет.
Config.SideJobs = {
	{
		Id = "papers",
		Name = "Газеты",
		Giver = Vector3.new(22, 0, -170),
		Yaw = 90,
		Target = Vector3.new(28, 0, -186),
		Pay = 12,
		Offer = "Разнесёшь газеты до ящика?",
		Hint = "Отнесите газеты к красному ящику и нажмите E",
		Done = "Газеты в ящике.",
	},
	{
		Id = "bins",
		Name = "Двор",
		Giver = Vector3.new(-22, 0, 40),
		Yaw = -90,
		Target = Vector3.new(-22, 0, 168),
		Pay = 15,
		Offer = "Дотащи мешок до дальнего бака.",
		Hint = "Отнесите мешок к баку и нажмите E",
		Done = "Бак закрыт.",
	},
	{
		Id = "parcel",
		Name = "Посылка",
		Giver = Vector3.new(48, 0, -184),
		Yaw = 180,
		Target = Vector3.new(100, 0, 44),
		Pay = 20,
		Offer = "Отнеси свёрток к пабу.",
		Hint = "Отнесите свёрток к пабу и нажмите E",
		Done = "Паб принял свёрток.",
	},
	{
		Id = "flowers",
		Name = "Цветы",
		Giver = Vector3.new(240, 0, -180),
		Yaw = 0,
		Target = Vector3.new(320, 0, -200),
		Pay = 10,
		Offer = "Поставь букет у дальней клумбы.",
		Hint = "Отнесите букет в парк и нажмите E",
		Done = "Букет на месте.",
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
