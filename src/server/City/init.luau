-- Построение каркаса города (мини-этап 1): местность, дороги, река с мостом,
-- районы, колесо обозрения, освещение. Вся статика генерируется кодом,
-- планировка — в src/shared/Config.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local rng = Random.new(42)

local City = {}

local cityModel

local COLORS = {
	Asphalt = Color3.fromRGB(50, 50, 54),
	Line = Color3.fromRGB(240, 240, 230),
	Grass = Color3.fromRGB(96, 140, 84),
	Water = Color3.fromRGB(70, 110, 140),
	Concrete = Color3.fromRGB(158, 155, 148),
	Plaza = Color3.fromRGB(180, 173, 160),
	Booth = Color3.fromRGB(196, 40, 40),
	WallLight = Color3.fromRGB(214, 210, 200),
	WallMid = Color3.fromRGB(160, 165, 172),
	WallDark = Color3.fromRGB(110, 114, 122),
	Glass = Color3.fromRGB(90, 120, 150),
	HouseWall = { Color3.fromRGB(226, 214, 190), Color3.fromRGB(214, 178, 148), Color3.fromRGB(200, 190, 180) },
	Roof = Color3.fromRGB(90, 70, 60),
	Trunk = Color3.fromRGB(96, 70, 48),
	Leaf = { Color3.fromRGB(70, 130, 60), Color3.fromRGB(90, 150, 70), Color3.fromRGB(60, 115, 55) },
	Pole = Color3.fromRGB(60, 60, 64),
	Lamp = Color3.fromRGB(255, 240, 200),
}

-- Утилита: создать закреплённую деталь в модели города
local function part(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = cityModel
	return p
end

local function box(
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: Color3,
	material: Enum.Material?
)
	return part(Vector3.new(sx, sy, sz), CFrame.new(x, y, z), color, material)
end

-- Вертикальный цилиндр (полюс, ствол): ось цилиндра X -> поворот вокруг Z
local function pole(
	x: number,
	y: number,
	z: number,
	height: number,
	diameter: number,
	color: Color3,
	material: Enum.Material?
)
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(90))
	local p = part(Vector3.new(height, diameter, diameter), cf, color, material)
	return p
end

-- Горизонтальный плоский диск (фонтан, пруд): ось цилиндра -> Y
local function disc(
	x: number,
	y: number,
	z: number,
	thickness: number,
	diameter: number,
	color: Color3,
	material: Enum.Material?
)
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(90))
	return part(Vector3.new(thickness, diameter, diameter), cf, color, material)
end

local function neonLine(x: number, y: number, z: number, sx: number, sz: number)
	local p = part(Vector3.new(sx, 0.06, sz), CFrame.new(x, y, z), COLORS.Line, Enum.Material.Neon)
	p.Transparency = 0.35
	p.CanCollide = false
	return p
end

local function billboard(parent: Part, text: string, studOffsetY: number)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.new(0, 260, 0, 64)
	gui.StudsOffset = Vector3.new(0, studOffsetY, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 220
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextStrokeTransparency = 0.4
	label.Parent = gui
	gui.Parent = parent
	return gui
end

-- === МЕСТНОСТЬ ===

local function buildGround()
	local C = Config.City
	local half = C.MapSize / 2
	local riverNear, riverFar = C.River.Near, C.River.Far

	-- Северная часть (весь город)
	box(0, -2, (-half + riverNear) / 2, C.MapSize, 4, riverNear + half, COLORS.Grass, Enum.Material.Grass)
	-- Южный берег
	box(0, -2, (riverFar + half) / 2, C.MapSize, 4, half - riverFar, COLORS.Grass, Enum.Material.Grass)

	-- Река
	local water =
		box(0, -1.9, (riverNear + riverFar) / 2, C.MapSize, 2, riverFar - riverNear, COLORS.Water, Enum.Material.Water)
	water.Transparency = 0.35
	water.CanCollide = false

	-- Бетонные парапеты вдоль берега
	box(0, 0.35, riverNear + 1, C.MapSize, 0.7, 2, COLORS.Concrete, Enum.Material.Concrete)
	box(0, 0.35, riverFar - 1, C.MapSize, 0.7, 2, COLORS.Concrete, Enum.Material.Concrete)
end

-- === ДОРОГИ ===

local function buildRoads()
	local C = Config.City
	local half = C.MapSize / 2
	local w = C.RoadWidth

	-- Вертикальные (северная часть, до реки); главная дорога BridgeX идёт до самого юга
	for _, x in C.VerticalRoadsX do
		local z1 = C.River.Near
		box(x, 0.05, (-half + z1) / 2, w, 0.4, z1 + half, COLORS.Asphalt, Enum.Material.Asphalt)
		neonLine(x, 0.36, (-half + z1) / 2, 0.6, z1 + half)
	end
	-- Продолжение главной дороги по южному берегу
	local southFrom, southTo = C.River.Far, half
	box(C.BridgeX, 0.05, (southFrom + southTo) / 2, w, 0.4, southTo - southFrom, COLORS.Asphalt, Enum.Material.Asphalt)
	neonLine(C.BridgeX, 0.36, (southFrom + southTo) / 2, 0.6, southTo - southFrom)

	-- Горизонтальные (вся ширина карты)
	for _, z in C.HorizontalRoadsZ do
		box(0, 0.1, z, C.MapSize, 0.4, w, COLORS.Asphalt, Enum.Material.Asphalt)
		neonLine(0, 0.41, z, C.MapSize, 0.6)
	end
end

local function buildBridge()
	local C = Config.City
	local deckLen = (C.River.Far - C.River.Near) + 12
	local zc = (C.River.Near + C.River.Far) / 2

	box(C.BridgeX, 0.05, zc, C.BridgeWidth, 0.5, deckLen, COLORS.Asphalt, Enum.Material.Asphalt)
	neonLine(C.BridgeX, 0.36, zc, 0.6, deckLen)

	local railX = C.BridgeWidth / 2 - 0.6
	box(C.BridgeX - railX, 1.8, zc, 0.8, 3, deckLen, COLORS.WallDark, Enum.Material.Concrete)
	box(C.BridgeX + railX, 1.8, zc, 0.8, 3, deckLen, COLORS.WallDark, Enum.Material.Concrete)

	-- Опоры в воде
	for _, zz in { zc - 18, zc + 18 } do
		for _, xx in { C.BridgeX - 10, C.BridgeX + 10 } do
			pole(xx, -2, zz, 6, 3, COLORS.Concrete, Enum.Material.Concrete)
		end
	end
end

-- === ДЕЛОВОЙ РАЙОН ===

local function buildBusiness()
	-- Офисы между дорогами (x: -280 и -140 вертикальные, z: -280 и -140 горизонтальные)
	local cols = { { x = -322, maxW = 44 }, { x = -210, maxW = 88 }, { x = -95, maxW = 44 } }
	local rows = { { z = -318, maxD = 44 }, { z = -212, maxD = 88 } }
	local palette = { COLORS.WallLight, COLORS.WallMid, COLORS.WallDark, Color3.fromRGB(150, 160, 175) }

	for _, col in cols do
		for _, row in rows do
			local w = rng:NextInteger(36, col.maxW)
			local d = rng:NextInteger(36, row.maxD)
			local h = rng:NextInteger(24, 64)
			local color = palette[rng:NextInteger(1, #palette)]

			box(col.x, h / 2, row.z, w, h, d, color, Enum.Material.Concrete)
			box(col.x, h + 0.5, row.z, w + 2, 1, d + 2, COLORS.WallDark, Enum.Material.Concrete)

			-- Остекление (передний и задний фасады)
			local glass = part(
				Vector3.new(w * 0.72, h * 0.72, 0.3),
				CFrame.new(col.x, h / 2, row.z + d / 2 + 0.1),
				COLORS.Glass,
				Enum.Material.Glass
			)
			glass.Transparency = 0.45
			local glass2 = part(
				Vector3.new(w * 0.72, h * 0.72, 0.3),
				CFrame.new(col.x, h / 2, row.z - d / 2 - 0.1),
				COLORS.Glass,
				Enum.Material.Glass
			)
			glass2.Transparency = 0.45
		end
	end
end

-- === СИТИ-ЦЕНТР: площадь, ратуша, фонтан, будки ===

local function buildCenter()
	local plazaX, plazaZ = 75, -250

	-- Площадь
	box(plazaX, 0.12, plazaZ, 130, 0.24, 80, COLORS.Plaza, Enum.Material.Concrete)

	-- Ратуша (северный край площади)
	local hx, hz = plazaX, plazaZ - 26
	box(hx, 14, hz, 70, 28, 22, COLORS.WallLight, Enum.Material.Concrete)
	box(hx, 28.8, hz, 74, 1.6, 26, COLORS.WallDark, Enum.Material.Concrete)
	for i = 0, 5 do
		local cx = hx - 30 + i * 12
		pole(cx, 9, hz + 14, 18, 2.4, COLORS.WallLight, Enum.Material.Marble)
	end

	-- Фонтан в центре площади
	local fx, fz = plazaX, plazaZ + 8
	disc(fx, 0.5, fz, 1, 16, COLORS.Concrete, Enum.Material.Concrete)
	local water = disc(fx, 0.9, fz, 0.5, 13, COLORS.Water, Enum.Material.Water)
	water.Transparency = 0.3
	water.CanCollide = false
	pole(fx, 3, fz, 5, 2, COLORS.Concrete, Enum.Material.Concrete)
	local top = Instance.new("Part")
	top.Shape = Enum.PartType.Ball
	top.Size = Vector3.new(3, 3, 3)
	top.CFrame = CFrame.new(fx, 6, fz)
	top.Color = COLORS.Concrete
	top.Material = Enum.Material.Concrete
	top.Anchored = true
	top.Parent = cityModel

	-- Красные телефонные будки (кино-атмосфера)
	for _, offset in { { -56, 28 }, { 56, 28 } } do
		local bx, bz = plazaX + offset[1], plazaZ + offset[2]
		box(bx, 4, bz, 4, 8, 4, COLORS.Booth, Enum.Material.SmoothPlastic)
		local win = box(bx, 5, bz, 4.2, 4, 4.2, Color3.fromRGB(40, 40, 44), Enum.Material.Glass)
		win.Transparency = 0.4
	end

	-- Скамейки
	for _, offset in { { -30, 20 }, { 30, 20 }, { 0, -6 } } do
		box(plazaX + offset[1], 0.8, plazaZ + offset[2], 8, 0.5, 2.5, COLORS.Trunk, Enum.Material.Wood)
	end
end

-- === ПАРК ===

local function buildPark()
	-- Деревья (фиксированные позиции между дорогой x=280)
	local spots = {
		{ 232, -322 },
		{ 258, -322 },
		{ 306, -322 },
		{ 332, -322 },
		{ 232, -258 },
		{ 258, -258 },
		{ 306, -258 },
		{ 332, -258 },
		{ 232, -196 },
		{ 258, -196 },
		{ 232, -128 },
		{ 258, -128 },
		{ 306, -128 },
		{ 332, -128 },
		{ 232, -66 },
		{ 258, -66 },
		{ 306, -66 },
		{ 332, -66 },
	}
	for _, s in spots do
		local leafColor = COLORS.Leaf[rng:NextInteger(1, #COLORS.Leaf)]
		local h = rng:NextNumber(4.5, 6.5)
		pole(s[1], h / 2, s[2], h, 1.2, COLORS.Trunk, Enum.Material.Wood)
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		local r = rng:NextNumber(4, 6)
		ball.Size = Vector3.new(r, r, r)
		ball.CFrame = CFrame.new(s[1], h + r / 2 - 0.5, s[2])
		ball.Color = leafColor
		ball.Material = Enum.Material.Grass
		ball.Anchored = true
		ball.Parent = cityModel
	end

	-- Пруд
	local pond = disc(310, 0.3, -160, 0.6, 40, COLORS.Water, Enum.Material.Water)
	pond.Transparency = 0.35
	pond.CanCollide = false
	local ring = disc(310, 0.25, -160, 0.5, 44, COLORS.Concrete, Enum.Material.Concrete)
	ring.CanCollide = false

	-- Скамейки у пруда
	box(284, 0.8, -160, 2.5, 0.5, 8, COLORS.Trunk, Enum.Material.Wood)
	box(310, 0.8, -134, 8, 0.5, 2.5, COLORS.Trunk, Enum.Material.Wood)
end

-- === СТАРЫЙ КВАРТАЛ ===

local function buildOldTown()
	local houses = {
		{ 40, 60 },
		{ 90, 168 },
		{ 190, 60 },
		{ 240, 168 },
		{ 290, 60 },
		{ 300, 20 },
	}
	for i, h in houses do
		local x, z = h[1], h[2]
		local wall = COLORS.HouseWall[(i % #COLORS.HouseWall) + 1]
		local flip = (i % 2 == 0) and 180 or 0

		box(x, 3.5, z, 12, 7, 9, wall, Enum.Material.Brick)
		local roof = part(
			Vector3.new(13, 4, 10.5),
			CFrame.new(x, 9, z) * CFrame.Angles(0, math.rad(flip), 0),
			COLORS.Roof,
			Enum.Material.Wood
		)
		roof.Shape = Enum.PartType.Wedge
		-- Дверь и труба
		local door = box(x, 1.8, z + 4.6, 2.4, 3.6, 0.4, COLORS.Roof, Enum.Material.Wood)
		door.CanCollide = false
		box(x + 4, 10, z - 2, 1.2, 3, 1.2, COLORS.WallDark, Enum.Material.Brick)
	end
end

-- === ЖИЛОЙ КВАРТАЛ (заготовка под этап 3) ===

local function buildResidential()
	local plateColor = Color3.fromRGB(150, 138, 110)
	local plots = {
		{ -320, -100 },
		{ -260, -100 },
		{ -200, -100 },
		{ -320, -40 },
		{ -260, -40 },
		{ -200, -40 },
		{ -320, 40 },
		{ -260, 40 },
		{ -200, 40 },
		{ -320, 100 },
		{ -260, 100 },
		{ -200, 100 },
	}
	for _, p in plots do
		box(p[1], 0.15, p[2], 26, 0.3, 26, plateColor, Enum.Material.Ground)
	end
	-- Указатель будущего района
	local sign = pole(-170, 2.5, 20, 5, 0.6, COLORS.Pole, Enum.Material.Metal)
	billboard(sign, "Жилой квартал · этап 3", 4)
end

-- === ЮЖНЫЙ БЕРЕГ: КОЛЕСО ОБОЗРЕНИЯ ===

local function buildSouthBank()
	local cx, cy, cz = 150, 30, 300
	local R = 26

	-- Обод (24 сегмента в плоскости XY)
	local segLen = 2 * math.pi * R / 24 + 0.6
	for i = 0, 23 do
		local a = i * 15
		local px = cx + R * math.cos(math.rad(a))
		local py = cy + R * math.sin(math.rad(a))
		local cf = CFrame.new(px, py, cz) * CFrame.Angles(0, 0, math.rad(a + 90))
		part(Vector3.new(segLen, 0.7, 0.7), cf, COLORS.Booth, Enum.Material.Metal)
	end
	-- Спицы
	for i = 0, 7 do
		local a = i * 45
		local mx = cx + (R / 2) * math.cos(math.rad(a))
		local my = cy + (R / 2) * math.sin(math.rad(a))
		local cf = CFrame.new(mx, my, cz) * CFrame.Angles(0, 0, math.rad(a))
		part(Vector3.new(R - 1, 0.4, 0.4), cf, COLORS.Pole, Enum.Material.Metal)
	end
	-- Ступица (ось колеса вдоль Z)
	local hub = part(
		Vector3.new(4, 3.4, 3.4),
		CFrame.new(cx, cy, cz) * CFrame.Angles(0, math.rad(90), 0),
		COLORS.Pole,
		Enum.Material.Metal
	)
	hub.Shape = Enum.PartType.Cylinder
	-- Опоры-ноги
	for _, side in { -1, 1 } do
		local legLen = math.sqrt(14 * 14 + cy * cy) + 1
		local midX = cx + side * 7
		local cf = CFrame.new(midX, cy / 2, cz) * CFrame.Angles(0, 0, math.rad(side * math.deg(math.atan(14 / cy))))
		part(Vector3.new(1, legLen, 1), cf, COLORS.Pole, Enum.Material.Metal)
	end
	-- Кабинки (8, статичные)
	local cabins = {
		Color3.fromRGB(230, 60, 60),
		Color3.fromRGB(70, 120, 220),
		Color3.fromRGB(240, 200, 60),
		Color3.fromRGB(80, 180, 90),
		Color3.fromRGB(230, 130, 50),
		Color3.fromRGB(160, 80, 200),
	}
	for i = 0, 7 do
		local a = i * 45
		local px = cx + R * math.cos(math.rad(a))
		local py = cy + R * math.sin(math.rad(a)) - 2.5
		local cab = box(px, py, cz, 3.4, 3.4, 3.4, cabins[(i % #cabins) + 1], Enum.Material.SmoothPlastic)
		cab.CanCollide = false
	end
end

-- === УЛИЧНОЕ ОСВЕЩЕНИЕ ===

local function streetlight(x: number, z: number)
	pole(x, 3.5, z, 7, 0.5, COLORS.Pole, Enum.Material.Metal)
	local lamp = box(x, 7.3, z, 1.6, 0.8, 1.6, COLORS.Lamp, Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Range = 18
	light.Brightness = 1.1
	light.Color = COLORS.Lamp
	light.Parent = lamp
end

local function buildStreetlights()
	for z = -330, 180, 66 do
		streetlight(-18, z)
		streetlight(18, z)
	end
	for _, pos in { { 40, -282 }, { 110, -282 }, { 40, -218 }, { 110, -218 } } do
		streetlight(pos[1], pos[2])
	end
	streetlight(250, -100)
	streetlight(250, -220)
end

-- === СПАВН ===

local function buildSpawn()
	local C = Config.City

	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Size = Vector3.new(12, 1, 12)
	spawnLoc.CFrame = CFrame.new(C.Spawn)
	spawnLoc.Anchored = true
	spawnLoc.Neutral = true
	spawnLoc.Duration = 0
	spawnLoc.Color = COLORS.Concrete
	spawnLoc.Material = Enum.Material.Concrete
	spawnLoc.Parent = cityModel
end

-- === ЖИВОЙ ГОРОД: тротуары, зебры, уличные предметы ===

local SIDEWALK_COLOR = Color3.fromRGB(168, 164, 156)

-- Отрезки [lo, hi] между «запрещёнными» полосами вокруг координат breaks (±pad)
local function freeSegments(breaks: { number }, lo: number, hi: number, pad: number): { { number } }
	local segs: { { number } } = {}
	local cursor = lo
	for _, b in breaks do
		local b0, b1 = b - pad, b + pad
		if b0 > cursor then
			table.insert(segs, { cursor, math.min(b0, hi) })
		end
		cursor = math.max(cursor, b1)
	end
	if cursor < hi then
		table.insert(segs, { cursor, hi })
	end
	return segs
end

local function buildSidewalks()
	local C = Config.City
	local half = C.MapSize / 2
	local off = C.RoadWidth / 2 + 3 -- 15: тротуар примыкает к дороге

	-- Вертикальные дороги: тротуары по обе стороны, разрывы на горизонтальных дорогах и реке
	for _, x in C.VerticalRoadsX do
		local breaks = table.clone(C.HorizontalRoadsZ)
		if x == C.BridgeX then
			table.insert(breaks, (C.River.Near + C.River.Far) / 2) -- река: разрыв с запасом pad
			local segsNorth = freeSegments(C.HorizontalRoadsZ, -half, C.River.Near - 6, 15)
			local segsSouth = freeSegments({}, C.River.Far + 6, half, 15)
			for _, side in { -1, 1 } do
				for _, s in segsNorth do
					box(
						x + side * off,
						0.1,
						(s[1] + s[2]) / 2,
						6,
						0.6,
						s[2] - s[1],
						SIDEWALK_COLOR,
						Enum.Material.Concrete
					)
				end
				for _, s in segsSouth do
					box(
						x + side * off,
						0.1,
						(s[1] + s[2]) / 2,
						6,
						0.6,
						s[2] - s[1],
						SIDEWALK_COLOR,
						Enum.Material.Concrete
					)
				end
			end
		else
			local segs = freeSegments(breaks, -half, C.River.Near - 6, 15)
			for _, side in { -1, 1 } do
				for _, s in segs do
					box(
						x + side * off,
						0.1,
						(s[1] + s[2]) / 2,
						6,
						0.6,
						s[2] - s[1],
						SIDEWALK_COLOR,
						Enum.Material.Concrete
					)
				end
			end
		end
	end

	-- Горизонтальные дороги: тротуары по обе стороны, разрывы на вертикальных дорогах
	for _, z in C.HorizontalRoadsZ do
		local segs = freeSegments(C.VerticalRoadsX, -half, half, 15)
		for _, side in { -1, 1 } do
			for _, s in segs do
				box(
					(s[1] + s[2]) / 2,
					0.16,
					z + side * off,
					s[2] - s[1],
					0.6,
					6,
					SIDEWALK_COLOR,
					Enum.Material.Concrete
				)
			end
		end
	end
end

local function buildCrosswalks()
	local C = Config.City
	-- Зебры чуть севернее каждого перекрёстка (по вертикальной дороге)
	for _, vx in C.VerticalRoadsX do
		for _, hz in C.HorizontalRoadsZ do
			for _, dx in { -8, -4, 0, 4, 8 } do
				local p = part(
					Vector3.new(1.4, 0.06, 8),
					CFrame.new(vx + dx, 0.28, hz - 20),
					COLORS.Line,
					Enum.Material.SmoothPlastic
				)
				p.CanCollide = false
			end
		end
	end
end

local function busStop(x: number, z: number)
	pole(x, 3.4, z, 6, 0.4, COLORS.Pole, Enum.Material.Metal)
	local sign = box(x, 6.2, z, 2.2, 1.2, 0.2, Color3.fromRGB(40, 90, 160), Enum.Material.SmoothPlastic)
	billboard(sign, "BUS", 1)
	box(x + 3, 0.9, z, 6, 0.4, 2, COLORS.Trunk, Enum.Material.Wood)
end

local function buildStreetProps()
	-- Остановки вдоль главной дороги и дороги z=0
	busStop(16, -200)
	busStop(-16, 100)
	busStop(28, -20)
	busStop(-28, 60)

	-- Урны
	for _, pos in { { 58, -232 }, { 92, -232 }, { 240, -70 }, { 268, -150 }, { 12, 150 } } do
		pole(pos[1], 1.9, pos[2], 3, 1.6, Color3.fromRGB(50, 80, 55), Enum.Material.Metal)
	end

	-- Почтовый ящик на площади
	box(55, 2, -235, 1.6, 3.2, 1.2, COLORS.Booth, Enum.Material.Metal)
	box(55, 3.8, -235, 2, 0.6, 1.5, COLORS.Booth, Enum.Material.Metal)
end

-- === ОСВЕЩЕНИЕ СЦЕНЫ ===

local function setupLighting()
	local Lighting = game:GetService("Lighting")
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.2
	Lighting.GlobalShadows = true
	Lighting.Ambient = Color3.fromRGB(92, 92, 102)
	Lighting.OutdoorAmbient = Color3.fromRGB(112, 112, 122)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.4

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.32
	atmosphere.Offset = 0.8
	atmosphere.Color = Color3.fromRGB(199, 199, 199)
	atmosphere.Decay = Color3.fromRGB(106, 112, 125)
	atmosphere.Glare = 0.2
	atmosphere.Haze = 1.4
	atmosphere.Parent = Lighting
end

-- === СБОРКА ===

function City.Build()
	if cityModel then
		return cityModel
	end

	cityModel = Instance.new("Model")
	cityModel.Name = "London"

	buildGround()
	buildRoads()
	buildBridge()
	buildSidewalks()
	buildCrosswalks()
	buildBusiness()
	buildCenter()
	buildPark()
	buildOldTown()
	buildResidential()
	buildSouthBank()
	buildStreetlights()
	buildStreetProps()
	buildSpawn()
	setupLighting()

	cityModel.Parent = workspace
	return cityModel
end

return City
