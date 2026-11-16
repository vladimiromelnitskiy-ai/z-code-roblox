-- Каркас и детали города: местность, дороги с тротуарами и зебрами,
-- детализированные здания (офисы, террасы, витрины, ратуша с часами),
-- уличная мебель, светофоры и маячки Белиша, парк, набережная.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local rng = Random.new(42)

local City = {}

local cityModel

-- Анимируемые объекты
local trafficLights: { { red: Part, yellow: Part, green: Part, phase: number } } = {}
local beacons: { { globe: Part, phase: number } } = {}
local clockHands: { { part: Part, len: number, speed: number, base: CFrame } } = {}
local pigeons: { { body: Part, head: Part, from: Vector3, to: Vector3, yaw: number, timer: number, hopLeft: number } } =
	{}

-- === ПАЛИТРЫ ===

local COLORS = {
	Asphalt = Color3.fromRGB(50, 50, 54),
	Line = Color3.fromRGB(240, 240, 230),
	Grass = Color3.fromRGB(96, 140, 84),
	Water = Color3.fromRGB(70, 110, 140),
	Concrete = Color3.fromRGB(158, 155, 148),
	Plaza = Color3.fromRGB(180, 173, 160),
	Booth = Color3.fromRGB(196, 40, 40),
	Trunk = Color3.fromRGB(96, 70, 48),
	Pole = Color3.fromRGB(60, 60, 64),
	Lamp = Color3.fromRGB(255, 240, 200),
	White = Color3.fromRGB(238, 235, 226),
	Glass = Color3.fromRGB(105, 135, 160),
	Stone = Color3.fromRGB(196, 192, 182),
	StoneDark = Color3.fromRGB(150, 146, 138),
	Sidewalk = Color3.fromRGB(112, 109, 103),
	Cobble = Color3.fromRGB(140, 136, 128),
	Roof = Color3.fromRGB(90, 70, 60),
	Dark = Color3.fromRGB(40, 40, 44),
}

local BRICKS = {
	Color3.fromRGB(168, 88, 66),
	Color3.fromRGB(150, 78, 58),
	Color3.fromRGB(194, 170, 120),
	Color3.fromRGB(180, 158, 112),
}

local OFFICE_WALLS = {
	Color3.fromRGB(178, 178, 176),
	Color3.fromRGB(160, 168, 176),
	Color3.fromRGB(196, 190, 178),
	Color3.fromRGB(150, 155, 165),
}

local DOOR_COLORS = {
	Color3.fromRGB(50, 90, 160),
	Color3.fromRGB(170, 60, 50),
	Color3.fromRGB(60, 130, 80),
	Color3.fromRGB(200, 150, 50),
	Color3.fromRGB(70, 70, 80),
	Color3.fromRGB(150, 90, 160),
}

local CAR_COLORS = {
	Color3.fromRGB(200, 200, 205),
	Color3.fromRGB(40, 42, 48),
	Color3.fromRGB(160, 40, 40),
	Color3.fromRGB(50, 70, 130),
	Color3.fromRGB(90, 110, 90),
	Color3.fromRGB(220, 180, 60),
}

local FLOWERS = {
	Color3.fromRGB(220, 70, 90),
	Color3.fromRGB(245, 210, 80),
	Color3.fromRGB(240, 150, 170),
	Color3.fromRGB(245, 245, 240),
	Color3.fromRGB(150, 110, 200),
}

local LEAF_COLORS = {
	Color3.fromRGB(70, 130, 60),
	Color3.fromRGB(90, 150, 70),
	Color3.fromRGB(60, 115, 55),
	Color3.fromRGB(110, 160, 75),
}

-- === БАЗОВЫЕ ХЕЛПЕРЫ ===

local function part(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanTouch = false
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
): Part
	return part(Vector3.new(sx, sy, sz), CFrame.new(x, y, z), color, material)
end

local function ball(x: number, y: number, z: number, diameter: number, color: Color3, material: Enum.Material?): Part
	local p = part(Vector3.new(diameter, diameter, diameter), CFrame.new(x, y, z), color, material)
	p.Shape = Enum.PartType.Ball
	return p
end

-- Вертикальный цилиндр
local function pole(
	x: number,
	y: number,
	z: number,
	height: number,
	diameter: number,
	color: Color3,
	material: Enum.Material?
): Part
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(90))
	return part(Vector3.new(height, diameter, diameter), cf, color, material)
end

-- Плоский горизонтальный диск
local function disc(
	x: number,
	y: number,
	z: number,
	thickness: number,
	diameter: number,
	color: Color3,
	material: Enum.Material?
): Part
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(90))
	return part(Vector3.new(thickness, diameter, diameter), cf, color, material)
end

local function wedge(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = part(size, cf, color, material)
	p.Shape = Enum.PartType.Wedge
	return p
end

-- Текст на грани детали (вывески, часы)
local function surfaceText(parent: Part, text: string, face: Enum.NormalId, textColor: Color3?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = textColor or Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = gui
	gui.Parent = parent
	return label
end

local function newModel(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = cityModel
	return m
end

-- === МЕСТНОСТЬ И ДОРОГИ ===

local function buildGround()
	local C = Config.City
	local half = C.MapSize / 2
	local riverNear, riverFar = C.River.Near, C.River.Far

	box(0, -2, (-half + riverNear) / 2, C.MapSize, 4, riverNear + half, COLORS.Grass, Enum.Material.Grass)
	box(0, -2, (riverFar + half) / 2, C.MapSize, 4, half - riverFar, COLORS.Grass, Enum.Material.Grass)

	local water =
		box(0, -1.9, (riverNear + riverFar) / 2, C.MapSize, 2, riverFar - riverNear, COLORS.Water, Enum.Material.Water)
	water.Transparency = 0.35
	water.CanCollide = false

	box(0, 0.35, riverNear + 1, C.MapSize, 0.7, 2, COLORS.Concrete, Enum.Material.Concrete)
	box(0, 0.35, riverFar - 1, C.MapSize, 0.7, 2, COLORS.Concrete, Enum.Material.Concrete)
end

local function paintLine(x: number, y: number, z: number, sx: number, sz: number): Part
	local p = part(Vector3.new(sx, 0.06, sz), CFrame.new(x, y, z), COLORS.Line, Enum.Material.SmoothPlastic)
	p.CanCollide = false
	return p
end

-- Пунктир осевой линии
local function dashLine(x: number, z0: number, z1: number)
	local step, dashLen = 18, 4
	local n = math.floor(math.abs(z1 - z0) / step)
	local dir = (z1 > z0) and 1 or -1
	for i = 0, n do
		paintLine(x, 0.31, z0 + dir * (i * step + dashLen / 2), 0.6, dashLen)
	end
end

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

local function buildRoads()
	local C = Config.City
	local half = C.MapSize / 2
	local w = C.RoadWidth

	-- Все дороги одной толщины: верх на 0.25 (перекрёстки без ступенек)
	for _, x in C.VerticalRoadsX do
		local z1 = C.River.Near
		box(x, 0.05, (-half + z1) / 2, w, 0.4, z1 + half, COLORS.Asphalt, Enum.Material.Asphalt)
		if x == C.BridgeX then
			dashLine(x, -half, z1) -- главный проспект — пунктир
		else
			paintLine(x, 0.31, (-half + z1) / 2, 0.6, z1 + half)
		end
	end
	local southFrom, southTo = C.River.Far, half
	box(C.BridgeX, 0.05, (southFrom + southTo) / 2, w, 0.4, southTo - southFrom, COLORS.Asphalt, Enum.Material.Asphalt)
	dashLine(C.BridgeX, southFrom, southTo)

	-- Горизонтальные дороги — сплошное общее полотно (базой, верх 0.24),
	-- вертикальные ложатся сверху (верх 0.25): никаких стыков и провалов
	for _, z in C.HorizontalRoadsZ do
		box(0, 0.05, z, C.MapSize, 0.38, w, COLORS.Asphalt, Enum.Material.Asphalt)
		paintLine(0, 0.31, z, C.MapSize, 0.6)
	end
end

local function vintageLamp(x: number, z: number)
	pole(x, 2.6, z, 5.2, 0.5, COLORS.Pole, Enum.Material.Metal)
	local globe = ball(x, 5.6, z, 1.6, COLORS.Lamp, Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Range = 20
	light.Brightness = 1.2
	light.Color = COLORS.Lamp
	light.Parent = globe
end

local function buildBridge()
	local C = Config.City
	local deckLen = (C.River.Far - C.River.Near) + 12
	local zc = (C.River.Near + C.River.Far) / 2

	box(C.BridgeX, 0.05, zc, C.BridgeWidth, 0.4, deckLen, COLORS.Asphalt, Enum.Material.Asphalt)
	paintLine(C.BridgeX, 0.31, zc, 0.6, deckLen)

	local railX = C.BridgeWidth / 2 - 0.6
	box(C.BridgeX - railX, 1.8, zc, 0.8, 3, deckLen, COLORS.StoneDark, Enum.Material.Concrete)
	box(C.BridgeX + railX, 1.8, zc, 0.8, 3, deckLen, COLORS.StoneDark, Enum.Material.Concrete)

	for _, zz in { zc - 18, zc + 18 } do
		for _, xx in { C.BridgeX - 10, C.BridgeX + 10 } do
			pole(xx, -2, zz, 6, 3, COLORS.Concrete, Enum.Material.Concrete)
		end
	end

	vintageLamp(C.BridgeX - 13, C.River.Near + 3)
	vintageLamp(C.BridgeX + 13, C.River.Near + 3)
	vintageLamp(C.BridgeX - 13, C.River.Far - 3)
	vintageLamp(C.BridgeX + 13, C.River.Far - 3)
end

local function buildSidewalks()
	local C = Config.City
	local half = C.MapSize / 2
	local off = C.RoadWidth / 2 + 3

	for _, x in C.VerticalRoadsX do
		local segs = freeSegments(C.HorizontalRoadsZ, -half, C.River.Near - 6, 15)
		for _, side in { -1, 1 } do
			for _, s in segs do
				box(
					x + side * off,
					0.1,
					(s[1] + s[2]) / 2,
					6,
					0.4,
					s[2] - s[1],
					COLORS.Sidewalk,
					Enum.Material.Concrete
				)
			end
		end
		if x == C.BridgeX then
			for _, side in { -1, 1 } do
				box(
					x + side * off,
					0.1,
					(C.River.Far + 6 + half) / 2,
					6,
					0.4,
					half - C.River.Far - 6,
					COLORS.Sidewalk,
					Enum.Material.Concrete
				)
			end
		end
	end

	for _, z in C.HorizontalRoadsZ do
		local segs = freeSegments(C.VerticalRoadsX, -half, half, 15)
		for _, side in { -1, 1 } do
			for _, s in segs do
				box(
					(s[1] + s[2]) / 2,
					0.1,
					z + side * off,
					s[2] - s[1],
					0.4,
					6,
					COLORS.Sidewalk,
					Enum.Material.Concrete
				)
			end
		end
	end

	-- Углы тротуаров на перекрёстках (та же высота, без дырок)
	for _, vx in C.VerticalRoadsX do
		for _, hz in C.HorizontalRoadsZ do
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					box(vx + sx * off, 0.1, hz + sz * off, 6, 0.4, 6, COLORS.Sidewalk, Enum.Material.Concrete)
				end
			end
		end
	end
end

-- Зебры на всех перекрёстках + маячки Белиша на главном проспекте
local function buildCrosswalks()
	local C = Config.City

	for _, vx in C.VerticalRoadsX do
		for _, hz in C.HorizontalRoadsZ do
			for _, dx in { -6, 0, 6 } do
				local p = part(
					Vector3.new(2.2, 0.06, 8),
					CFrame.new(vx + dx, 0.28, hz - 20),
					COLORS.Line,
					Enum.Material.SmoothPlastic
				)
				p.CanCollide = false
			end
		end
	end

	for _, z in C.BelishaZebras do
		for _, side in { -15, 15 } do
			local x = side
			pole(x, 1.7, z, 3.4, 0.45, COLORS.Pole, Enum.Material.Metal)
			local band1 = disc(x, 1.1, z, 0.5, 0.5, COLORS.Dark)
			band1.CanCollide = false
			local band2 = disc(x, 2.4, z, 0.5, 0.5, COLORS.Dark)
			band2.CanCollide = false
			local globe = ball(x, 4.1, z, 1.5, Color3.fromRGB(255, 210, 60), Enum.Material.Neon)
			table.insert(beacons, { globe = globe, phase = (side > 0) and 0 or 0.35 })
		end
	end
end

-- === ДЕЛОВОЙ РАЙОН: ДЕТАЛИЗИРОВАННЫЕ ОФИСЫ ===

local function windowBand(centerCF: CFrame, len: number, mullions: number)
	local glass = part(Vector3.new(len * 0.8, 3, 0.3), centerCF, COLORS.Glass, Enum.Material.Glass)
	glass.Transparency = 0.45
	part(Vector3.new(len * 0.86, 0.5, 0.45), centerCF * CFrame.new(0, 1.75, 0), COLORS.White)
	part(Vector3.new(len * 0.86, 0.5, 0.45), centerCF * CFrame.new(0, -1.75, 0), COLORS.White)
	if mullions > 0 then
		for i = 1, mullions do
			local offset = -len * 0.4 + (i * len * 0.8 / (mullions + 1))
			part(Vector3.new(0.35, 3, 0.4), centerCF * CFrame.new(offset, 0, 0), COLORS.White)
		end
	end
end

local function detailedOffice(x: number, z: number, w: number, d: number, h: number, wall: Color3, isTallest: boolean)
	local model = newModel("Office")

	local function mpart(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
		local p = part(size, cf, color, material)
		p.Parent = model
		return p
	end

	mpart(Vector3.new(w, h, d), CFrame.new(x, h / 2, z), wall, Enum.Material.Concrete)
	mpart(Vector3.new(w + 0.8, 5, d + 0.8), CFrame.new(x, 2.5, z), COLORS.StoneDark, Enum.Material.Concrete)

	local floors = math.max(1, math.floor((h - 5) / 7))
	for i = 1, floors do
		local y = 8.5 + (i - 1) * 7
		windowBand(CFrame.new(x, y, z - d / 2 - 0.15), w, 2)
		windowBand(CFrame.new(x, y, z + d / 2 + 0.15) * CFrame.Angles(0, math.rad(180), 0), w, 0)
		windowBand(CFrame.new(x - w / 2 - 0.15, y, z) * CFrame.Angles(0, math.rad(90), 0), d, 0)
		windowBand(CFrame.new(x + w / 2 + 0.15, y, z) * CFrame.Angles(0, math.rad(-90), 0), d, 0)
	end

	-- Вход
	mpart(Vector3.new(4.5, 6.4, 0.4), CFrame.new(x - w * 0.25, 3.2, z - d / 2 - 0.2), COLORS.Dark, Enum.Material.Glass)
	mpart(
		Vector3.new(6.5, 0.5, 2.4),
		CFrame.new(x - w * 0.25, 6.8, z - d / 2 - 1.1),
		COLORS.StoneDark,
		Enum.Material.Concrete
	)
	local lobbyWin = mpart(
		Vector3.new(w * 0.3, 3.6, 0.35),
		CFrame.new(x + w * 0.25, 3.2, z - d / 2 - 0.15),
		COLORS.Glass,
		Enum.Material.Glass
	)
	lobbyWin.Transparency = 0.4

	-- Карниз и парапет
	mpart(Vector3.new(w + 1.6, 0.9, d + 1.6), CFrame.new(x, h + 0.45, z), COLORS.Stone, Enum.Material.Concrete)
	mpart(Vector3.new(w + 1.6, 1.1, 0.5), CFrame.new(x, h + 1.4, z - d / 2 - 0.55), wall, Enum.Material.Concrete)
	mpart(Vector3.new(w + 1.6, 1.1, 0.5), CFrame.new(x, h + 1.4, z + d / 2 + 0.55), wall, Enum.Material.Concrete)

	-- Кровельное оборудование
	mpart(Vector3.new(4, 2, 3), CFrame.new(x - w * 0.25, h + 1.9, z), COLORS.StoneDark, Enum.Material.Metal)
	mpart(Vector3.new(3, 1.6, 2.4), CFrame.new(x + w * 0.28, h + 1.6, z + d * 0.2), COLORS.Dark, Enum.Material.Metal)
	if isTallest then
		pole(x + w * 0.4, h + 6, z - d * 0.3, 8, 0.3, COLORS.Pole, Enum.Material.Metal)
		ball(x + w * 0.4, h + 10.2, z - d * 0.3, 0.8, COLORS.Dark)
	end
end

local function buildBusiness()
	local cols = { { x = -322, maxW = 44 }, { x = -210, maxW = 88 }, { x = -95, maxW = 44 } }
	local rows = { { z = -318, maxD = 44 }, { z = -212, maxD = 88 } }
	local tallest = 0

	local specs = {}
	for _, col in cols do
		for _, row in rows do
			local h = rng:NextInteger(24, 64)
			tallest = math.max(tallest, h)
			table.insert(specs, {
				x = col.x,
				z = row.z,
				w = rng:NextInteger(36, col.maxW),
				d = rng:NextInteger(36, row.maxD),
				h = h,
				wall = OFFICE_WALLS[rng:NextInteger(1, #OFFICE_WALLS)],
			})
		end
	end
	for _, s in specs do
		detailedOffice(s.x, s.z, s.w, s.d, s.h, s.wall, s.h == tallest)
	end
end

-- === СТАРЫЙ КВАРТАЛ: ТЕРРАСНЫЕ РЯДЫ ===

local function terraceRow(x0: number, zBack: number, count: number, facesSouth: boolean)
	local model = newModel("Terrace")
	local hw, hd = 13, 13
	local totalW = hw * count
	local frontSign = facesSouth and 1 or -1
	local zc = facesSouth and (zBack + hd / 2) or (zBack - hd / 2)

	local function mpart(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
		local p = part(size, cf, color, material)
		p.Parent = model
		return p
	end

	-- Георгианский таунхаус: 4 этажа, штукатурный фасад, парапет
	local stucco = Color3.fromRGB(214, 206, 190)
	local brick = BRICKS[rng:NextInteger(1, #BRICKS)]
	local H = 15
	mpart(Vector3.new(totalW, 4, hd), CFrame.new(x0 + totalW / 2, 2, zc), brick, Enum.Material.Brick) -- цоколь
	mpart(
		Vector3.new(totalW, H - 4, hd),
		CFrame.new(x0 + totalW / 2, 4 + (H - 4) / 2, zc),
		stucco,
		Enum.Material.SmoothPlastic
	)
	-- Межэтажные тяги (band courses)
	for _, bandY in { 4, 7.6, 11.2 } do
		mpart(
			Vector3.new(totalW + 0.3, 0.35, hd + 0.3),
			CFrame.new(x0 + totalW / 2, bandY, zc),
			COLORS.Stone,
			Enum.Material.Concrete
		)
	end
	-- Венчающий карниз и парапет
	mpart(
		Vector3.new(totalW + 1.2, 0.8, hd + 1.2),
		CFrame.new(x0 + totalW / 2, H + 0.4, zc),
		COLORS.Stone,
		Enum.Material.Concrete
	)
	mpart(
		Vector3.new(totalW + 1.2, 1.1, 0.5),
		CFrame.new(x0 + totalW / 2, H + 1.3, zc + frontSign * (hd / 2 + 0.4)),
		stucco
	)

	local front = zc + frontSign * (hd / 2 + 0.05)

	for i = 0, count - 1 do
		local hx = x0 + hw / 2 + i * hw

		-- Парадная дверь с фрамугой-полукругом и портиком
		local doorColor = DOOR_COLORS[rng:NextInteger(1, #DOOR_COLORS)]
		mpart(Vector3.new(3.6, 6.2, 0.35), CFrame.new(hx - hw * 0.28, 3.4, front + frontSign * 0.12), COLORS.White)
		mpart(Vector3.new(2.6, 5.2, 0.3), CFrame.new(hx - hw * 0.28, 2.9, front + frontSign * 0.26), doorColor)
		local fanlight = part(
			Vector3.new(0.4, 3, 3),
			CFrame.new(hx - hw * 0.28, 6.9, front + frontSign * 0.16) * CFrame.Angles(0, math.rad(90), 0),
			COLORS.Glass,
			Enum.Material.Glass
		)
		fanlight.Shape = Enum.PartType.Cylinder
		fanlight.Parent = model
		fanlight.Transparency = 0.3
		mpart(
			Vector3.new(3, 0.5, 2),
			CFrame.new(hx - hw * 0.28, 0.35, front + frontSign * 1),
			COLORS.Stone,
			Enum.Material.Concrete
		)
		-- Пилястры у двери
		for _, dx in { -2.2, 2.2 } do
			mpart(
				Vector3.new(0.7, 6.4, 0.4),
				CFrame.new(hx - hw * 0.28 + dx, 3.5, front + frontSign * 0.18),
				COLORS.White
			)
		end
		mpart(
			Vector3.new(0.5, 0.7, 0.5),
			CFrame.new(hx - hw * 0.28 + 2.6, 5, front + frontSign * 0.35),
			COLORS.Lamp,
			Enum.Material.Neon
		)

		-- Окна-сэши: 3 этажа по два + цокольное
		local function sashWindow(wx: number, wy: number)
			mpart(Vector3.new(3.2, 3.6, 0.3), CFrame.new(wx, wy, front + frontSign * 0.1), COLORS.White)
			local g = mpart(
				Vector3.new(2.6, 3, 0.28),
				CFrame.new(wx, wy, front + frontSign * 0.16),
				COLORS.Glass,
				Enum.Material.Glass
			)
			g.Transparency = 0.4
			mpart(Vector3.new(0.26, 3, 0.32), CFrame.new(wx, wy, front + frontSign * 0.2), COLORS.White)
			-- подоконник
			mpart(
				Vector3.new(3.6, 0.3, 0.6),
				CFrame.new(wx, wy - 1.95, front + frontSign * 0.22),
				COLORS.Stone,
				Enum.Material.Concrete
			)
		end
		for _, wy in { 5.8, 9.2, 12.6 } do
			sashWindow(hx - hw * 0.2, wy)
			sashWindow(hx + hw * 0.2, wy)
		end
		sashWindow(hx + hw * 0.16, 2.2)

		-- Кованая ограда перед домом
		for _, fx in { hx - 5, hx, hx + 5 } do
			local rail =
				pole(fx, 0.85, front + frontSign * 2.6, 1.3, 0.18, Color3.fromRGB(35, 35, 38), Enum.Material.Metal)
			rail.Parent = model
		end
		local railTop = mpart(
			Vector3.new(hw - 1, 0.18, 0.18),
			CFrame.new(hx, 1.5, front + frontSign * 2.6),
			Color3.fromRGB(35, 35, 38),
			Enum.Material.Metal
		)
		railTop.CanCollide = false
	end

	-- Трубы по швам домов
	for i = 0, count - 1 do
		if i % 2 == 0 then
			local cx = x0 + i * hw
			mpart(Vector3.new(1.6, 3.4, 1.6), CFrame.new(cx, H + 1.8, zc), brick, Enum.Material.Brick)
			local pot = pole(cx, H + 3.6, zc, 1.8, 1, COLORS.Roof, Enum.Material.Slate)
			pot.Parent = model
		end
	end

	-- Булыжная дорожка перед домами
	local pathZ = front + frontSign * 2.6
	mpart(
		Vector3.new(totalW, 0.3, 3.6),
		CFrame.new(x0 + totalW / 2, 0.15, pathZ),
		COLORS.Cobble,
		Enum.Material.Cobblestone
	)
end

local function buildOldTown()
	terraceRow(20, 41.5, 6, true)
	terraceRow(20, 116.5, 6, false)
end

-- === ЦЕНТР: ВИТРИНЫ ===

local SHOPS = {
	{ name = "The Blue Door Books", color = Color3.fromRGB(50, 90, 160) },
	{ name = "Tea & Two Sugars", color = Color3.fromRGB(80, 140, 90) },
	{ name = "Pie & Mash Co.", color = Color3.fromRGB(170, 60, 50) },
	{ name = "Umbrella Port", color = Color3.fromRGB(70, 70, 80) },
	{ name = "Reel Records", color = Color3.fromRGB(150, 90, 160) },
}

local function buildShops()
	local count = #SHOPS
	local sw = 12
	local x0 = 30
	local zBack = -175
	local front = zBack + 16

	local brick = BRICKS[rng:NextInteger(2, #BRICKS)]
	part(Vector3.new(sw * count, 9, 16), CFrame.new(x0 + sw * count / 2, 4.5, zBack + 8), brick, Enum.Material.Brick)
	part(
		Vector3.new(sw * count + 1, 0.9, 17),
		CFrame.new(x0 + sw * count / 2, 9.4, zBack + 8),
		COLORS.Stone,
		Enum.Material.Concrete
	)

	for i, shop in SHOPS do
		local cx = x0 + sw * (i - 0.5)

		local fascia = part(Vector3.new(sw - 0.6, 1.8, 0.4), CFrame.new(cx, 7.6, front + 0.2), shop.color)
		surfaceText(fascia, shop.name, Enum.NormalId.Front)
		surfaceText(fascia, shop.name, Enum.NormalId.Back)

		part(Vector3.new(sw - 2.4, 4, 0.3), CFrame.new(cx, 3.4, front + 0.1), COLORS.White)
		local g =
			part(Vector3.new(sw - 3.2, 3.2, 0.26), CFrame.new(cx, 3.4, front + 0.16), COLORS.Glass, Enum.Material.Glass)
		g.Transparency = 0.35
		part(Vector3.new(sw - 1.6, 0.5, 0.9), CFrame.new(cx, 1.3, front + 0.4), COLORS.Stone, Enum.Material.Concrete)

		part(Vector3.new(2.2, 5.4, 0.3), CFrame.new(cx + sw * 0.32, 2.9, front + 0.15), shop.color)
		local dg = part(
			Vector3.new(1.4, 3, 0.26),
			CFrame.new(cx + sw * 0.32, 3.6, front + 0.2),
			COLORS.Glass,
			Enum.Material.Glass
		)
		dg.Transparency = 0.4

		part(
			Vector3.new(sw - 1.6, 0.3, 3),
			CFrame.new(cx, 6.1, front + 1.4) * CFrame.Angles(math.rad(-28), 0, 0),
			COLORS.Booth
		)
		part(
			Vector3.new(sw - 5.4, 0.3, 3),
			CFrame.new(cx, 6.1, front + 1.4) * CFrame.Angles(math.rad(-28), 0, 0),
			COLORS.White
		)

		ball(cx - 2.5, 1.9, front - 0.2, 1.1, FLOWERS[rng:NextInteger(1, #FLOWERS)])
		part(Vector3.new(1.4, 1.8, 1.1), CFrame.new(cx + 1.5, 2.2, front - 0.3), COLORS.Booth, Enum.Material.Wood)
		part(
			Vector3.new(1, 2.4, 0.9),
			CFrame.new(cx + 3.2, 2.5, front - 0.3),
			Color3.fromRGB(230, 220, 200),
			Enum.Material.Wood
		)

		part(Vector3.new(0.8, 8, 0.6), CFrame.new(cx + sw / 2, 4.5, front + 0.2), COLORS.White)

		-- Вывеска-кронштейн, висящая поперёк тротуара
		part(Vector3.new(0.2, 0.2, 1.6), CFrame.new(cx + 2.4, 8.6, front + 0.9), shop.color, Enum.Material.Metal)
		local hboard = part(Vector3.new(2.6, 1, 0.18), CFrame.new(cx + 2.4, 7.9, front + 1.7), shop.color)
		surfaceText(hboard, shop.name, Enum.NormalId.Left)
		surfaceText(hboard, shop.name, Enum.NormalId.Right)
	end
end

-- === ЦЕНТР: РАТУША, ПЛОЩАДЬ, РЫНОК ===

local function bench(x: number, z: number, yaw: number)
	local model = newModel("Bench")
	local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw), 0)
	local function mpart(size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?)
		local p = part(size, cf:ToWorldSpace(offset), color, material)
		p.Parent = model
		return p
	end
	mpart(Vector3.new(6, 0.35, 2), CFrame.new(0, 0.95, 0), COLORS.Trunk, Enum.Material.Wood)
	mpart(Vector3.new(6, 1.5, 0.35), CFrame.new(0, 1.75, -0.85), COLORS.Trunk, Enum.Material.Wood)
	mpart(Vector3.new(0.4, 0.8, 1.6), CFrame.new(-2.5, 0.4, 0), COLORS.Pole, Enum.Material.Metal)
	mpart(Vector3.new(0.4, 0.8, 1.6), CFrame.new(2.5, 0.4, 0), COLORS.Pole, Enum.Material.Metal)
end

local function buildTownHall()
	local hx, hz = 75, -246
	local model = newModel("TownHall")

	local function mpart(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
		local p = part(size, cf, color, material)
		p.Parent = model
		return p
	end

	mpart(Vector3.new(78, 0.6, 10), CFrame.new(hx, 0.3, hz + 16), COLORS.Stone, Enum.Material.Concrete)
	mpart(Vector3.new(74, 0.6, 6), CFrame.new(hx, 0.9, hz + 14), COLORS.Stone, Enum.Material.Concrete)
	mpart(Vector3.new(70, 26, 22), CFrame.new(hx, 13.9, hz), COLORS.Stone, Enum.Material.Concrete)
	mpart(Vector3.new(74, 1.2, 26), CFrame.new(hx, 27.5, hz), COLORS.StoneDark, Enum.Material.Concrete)

	-- Колоннада с капителями
	for i = 0, 5 do
		local cx = hx - 30 + i * 12
		local col = part(
			Vector3.new(20, 2.4, 2.4),
			CFrame.new(cx, 11.9, hz + 14) * CFrame.Angles(0, 0, math.rad(90)),
			COLORS.White,
			Enum.Material.Marble
		)
		col.Shape = Enum.PartType.Cylinder
		col.Parent = model
		mpart(Vector3.new(3, 0.8, 3), CFrame.new(cx, 21.5, hz + 14), COLORS.White, Enum.Material.Marble)
		mpart(Vector3.new(3.2, 0.8, 3.2), CFrame.new(cx, 2.1, hz + 14), COLORS.White, Enum.Material.Marble)
	end

	-- Фронтон
	local pw = 66
	for i = 0, 9 do
		local segW = pw / 10
		wedge(
			Vector3.new(segW + 0.5, 4 - i * 0.35, 4),
			CFrame.new(hx - pw / 2 + segW * (i + 0.5), 28.1 + i * 0.8, hz + 15.5) * CFrame.Angles(0, math.rad(90), 0),
			COLORS.White,
			Enum.Material.Marble
		)
	end

	-- Часовая башня (отсылка к Биг-Бену)
	local tz = hz + 2
	mpart(Vector3.new(8, 16, 8), CFrame.new(hx, 36, tz), COLORS.Stone, Enum.Material.Concrete)
	mpart(Vector3.new(9, 1, 9), CFrame.new(hx, 44.5, tz), COLORS.StoneDark, Enum.Material.Concrete)
	local face = disc(hx, 39, tz - 4.2, 0.5, 6, COLORS.White)
	surfaceText(face, "XII · III · VI · IX", Enum.NormalId.Front, Color3.fromRGB(40, 40, 44))
	local handBase = CFrame.new(hx, 39, tz - 4.6)
	local minute = mpart(Vector3.new(0.35, 2.4, 0.2), handBase, COLORS.Dark)
	local hour = mpart(Vector3.new(0.45, 1.6, 0.2), handBase, COLORS.Dark)
	table.insert(clockHands, { part = minute, len = 2.4, speed = 2 * math.pi / 60, base = handBase })
	table.insert(clockHands, { part = hour, len = 1.6, speed = 2 * math.pi / 720, base = handBase })
	wedge(
		Vector3.new(6, 5, 6),
		CFrame.new(hx, 47.5, tz) * CFrame.Angles(0, math.rad(45), 0),
		COLORS.Roof,
		Enum.Material.Slate
	)
	wedge(
		Vector3.new(6, 5, 6),
		CFrame.new(hx, 47.5, tz) * CFrame.Angles(0, math.rad(135), 0),
		COLORS.Roof,
		Enum.Material.Slate
	)
	ball(hx, 50.5, tz, 1.2, COLORS.Booth, Enum.Material.Metal)
end

-- Голубь у фонтана: прыгает и клюёт
local function spawnPigeon(x: number, z: number)
	local model = newModel("Pigeon")
	local grey = Color3.fromRGB(130, 132, 138)
	local body = ball(x, 0.6, z, 0.7, grey)
	body.Parent = model
	local head = ball(x, 0.95, z - 0.35, 0.36, Color3.fromRGB(90, 92, 98))
	head.Parent = model
	table.insert(pigeons, {
		body = body,
		head = head,
		from = Vector3.new(x, 0.6, z),
		to = Vector3.new(x, 0.6, z),
		yaw = rng:NextNumber(0, math.pi * 2),
		timer = rng:NextNumber(1, 3),
		hopLeft = 0,
	})
end

local function buildCenter()
	local plazaX, plazaZ = 75, -220

	-- Площадь как дорожное полотно (асфальт + разметка), а не серая плита
	local plaza = box(plazaX, 0.12, plazaZ, 130, 0.24, 80, COLORS.Asphalt, Enum.Material.Asphalt)
	plaza.CanTouch = false
	paintLine(plazaX, 0.28, plazaZ, 0.6, 70)
	for _, dx in { -20, -12, -4, 4, 12, 20 } do
		local stripe = part(
			Vector3.new(1.8, 0.06, 8),
			CFrame.new(plazaX + dx * 1.8, 0.26, plazaZ - 34),
			COLORS.Line,
			Enum.Material.SmoothPlastic
		)
		stripe.CanCollide = false
	end
	buildTownHall()

	local fx, fz = plazaX, plazaZ + 8
	disc(fx, 0.5, fz, 1, 16, COLORS.Stone, Enum.Material.Concrete)
	local water = disc(fx, 0.9, fz, 0.5, 13, COLORS.Water, Enum.Material.Water)
	water.Transparency = 0.3
	water.CanCollide = false
	pole(fx, 3, fz, 5, 2, COLORS.Stone, Enum.Material.Concrete)
	ball(fx, 6, fz, 3, COLORS.Stone, Enum.Material.Concrete)

	spawnPigeon(fx - 9, fz + 12)
	spawnPigeon(fx + 7, fz + 14)
	spawnPigeon(fx + 13, fz + 5)

	for _, offset in { { -56, 28 }, { 56, 28 } } do
		local bx, bz = plazaX + offset[1], plazaZ + offset[2]
		box(bx, 4, bz, 4, 8, 4, COLORS.Booth)
		local win = box(bx, 5, bz, 4.2, 4, 4.2, Color3.fromRGB(40, 40, 44), Enum.Material.Glass)
		win.Transparency = 0.4
		wedge(Vector3.new(4.4, 1, 4.4), CFrame.new(bx, 8.5, bz), COLORS.Booth)
	end

	bench(45, plazaZ + 20, 180)
	bench(105, plazaZ + 20, 180)
	bench(132, plazaZ + 8, 90)

	-- Рыночные палатки
	for _, sx in { 50, 100 } do
		local model = newModel("Stall")
		local function mpart(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
			local p = part(size, cf, color, material)
			p.Parent = model
			return p
		end
		local sz = plazaZ + 28
		for _, corner in { { -4, -2 }, { 4, -2 }, { -4, 2 }, { 4, 2 } } do
			mpart(
				Vector3.new(0.4, 6, 0.4),
				CFrame.new(sx + corner[1], 3, sz + corner[2]),
				COLORS.Trunk,
				Enum.Material.Wood
			)
		end
		mpart(Vector3.new(9, 0.5, 5), CFrame.new(sx, 2.8, sz), COLORS.Trunk, Enum.Material.Wood)
		mpart(
			Vector3.new(9.6, 0.3, 2.6),
			CFrame.new(sx, 6.4, sz - 1.2) * CFrame.Angles(math.rad(14), 0, 0),
			COLORS.Booth
		)
		mpart(
			Vector3.new(4.8, 0.3, 2.6),
			CFrame.new(sx - 2.4, 6.4, sz - 1.2) * CFrame.Angles(math.rad(14), 0, 0),
			COLORS.White
		)
		mpart(
			Vector3.new(4.8, 0.3, 2.6),
			CFrame.new(sx + 2.4, 6.4, sz - 1.2) * CFrame.Angles(math.rad(14), 0, 0),
			COLORS.White
		)
		for i = -1, 1 do
			local fruit = ball(sx + i * 2.6, 3.5, sz, 1.2, FLOWERS[rng:NextInteger(1, #FLOWERS)])
			fruit.Parent = model
			mpart(
				Vector3.new(1.4, 1.2, 1.2),
				CFrame.new(sx + i * 2.6 + 1.2, 3.6, sz),
				Color3.fromRGB(200, 170, 110),
				Enum.Material.Wood
			)
		end
	end
end

-- === ПАРК ===

local function tree(x: number, z: number)
	local h = rng:NextNumber(5, 7)
	pole(x, h / 2, z, h, 1.4, COLORS.Trunk, Enum.Material.Wood)
	ball(x, h + 1.4, z, rng:NextNumber(7, 9), LEAF_COLORS[rng:NextInteger(1, #LEAF_COLORS)], Enum.Material.Grass)
	ball(
		x + 1.6,
		h - 0.3,
		z + 1.1,
		rng:NextNumber(4.5, 6),
		LEAF_COLORS[rng:NextInteger(1, #LEAF_COLORS)],
		Enum.Material.Grass
	)
end

local function buildPark()
	box(300, 0.1, -110, 5, 0.2, 110, COLORS.Cobble, Enum.Material.Cobblestone)
	box(300, 0.1, -185, 60, 0.2, 5, COLORS.Cobble, Enum.Material.Cobblestone)

	local pond = disc(310, 0.3, -160, 0.6, 40, COLORS.Water, Enum.Material.Water)
	pond.Transparency = 0.35
	pond.CanCollide = false
	local ring = disc(310, 0.22, -160, 0.44, 46, COLORS.Stone, Enum.Material.Concrete)
	ring.CanCollide = false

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
		{ 226, -300 },
		{ 262, -92 },
	}
	for _, s in spots do
		tree(s[1], s[2])
	end

	for _, bed in { { 240, -300 }, { 262, -90 }, { 330, -320 }, { 240, -200 } } do
		disc(bed[1], 0.3, bed[2], 0.5, 6, Color3.fromRGB(90, 70, 55), Enum.Material.Ground)
		for i = 1, 7 do
			local a = (i / 7) * math.pi * 2
			ball(bed[1] + math.cos(a) * 1.9, 0.9, bed[2] + math.sin(a) * 1.9, 1, FLOWERS[rng:NextInteger(1, #FLOWERS)])
		end
	end

	bench(288, -157, 90)
	bench(310, -133, 0)
end

-- === ЖИЛОЙ КВАРТАЛ (заготовка этапа 3) ===

local function buildResidential()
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
	for i, p in plots do
		box(p[1], 0.15, p[2], 26, 0.3, 26, Color3.fromRGB(150, 138, 110), Enum.Material.Ground)
		box(p[1], 0.55, p[2] - 13, 26, 0.5, 0.6, COLORS.StoneDark, Enum.Material.Brick)
		box(p[1], 0.55, p[2] + 13, 26, 0.5, 0.6, COLORS.StoneDark, Enum.Material.Brick)
		box(p[1] - 13, 0.55, p[2], 0.6, 0.5, 26, COLORS.StoneDark, Enum.Material.Brick)
		box(p[1] + 13, 0.55, p[2], 0.6, 0.5, 26, COLORS.StoneDark, Enum.Material.Brick)
		if i % 4 == 0 then
			pole(p[1], 2, p[2] + 14.2, 4, 0.4, COLORS.Pole, Enum.Material.Metal)
			local board = box(p[1], 2.6, p[2] + 14.2, 2, 1.3, 0.15, Color3.fromRGB(120, 90, 60), Enum.Material.Wood)
			surfaceText(board, "ПРОДАЖА", Enum.NormalId.Front)
			surfaceText(board, "ПРОДАЖА", Enum.NormalId.Back)
		end
	end
end

-- === ЮЖНЫЙ БЕРЕГ ===

local function buildSouthBank()
	local cx, cy, cz = 150, 30, 300
	local R = 26

	local segLen = 2 * math.pi * R / 24 + 0.6
	for i = 0, 23 do
		local a = i * 15
		local px = cx + R * math.cos(math.rad(a))
		local py = cy + R * math.sin(math.rad(a))
		part(
			Vector3.new(segLen, 0.7, 0.7),
			CFrame.new(px, py, cz) * CFrame.Angles(0, 0, math.rad(a + 90)),
			COLORS.Booth,
			Enum.Material.Metal
		)
	end
	for i = 0, 7 do
		local a = i * 45
		part(
			Vector3.new(R - 1, 0.4, 0.4),
			CFrame.new(cx + (R / 2) * math.cos(math.rad(a)), cy + (R / 2) * math.sin(math.rad(a)), cz)
				* CFrame.Angles(0, 0, math.rad(a)),
			COLORS.Pole,
			Enum.Material.Metal
		)
	end
	local hub = part(
		Vector3.new(4, 3.4, 3.4),
		CFrame.new(cx, cy, cz) * CFrame.Angles(0, math.rad(90), 0),
		COLORS.Pole,
		Enum.Material.Metal
	)
	hub.Shape = Enum.PartType.Cylinder
	for _, side in { -1, 1 } do
		local legLen = math.sqrt(14 * 14 + cy * cy) + 1
		local cf = CFrame.new(cx + side * 7, cy / 2, cz)
			* CFrame.Angles(0, 0, math.rad(side * math.deg(math.atan(14 / cy))))
		part(Vector3.new(1, legLen, 1), cf, COLORS.Pole, Enum.Material.Metal)
	end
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
		local cab = box(
			cx + R * math.cos(math.rad(a)),
			cy + R * math.sin(math.rad(a)) - 2.5,
			cz,
			3.4,
			3.4,
			3.4,
			cabins[(i % #cabins) + 1]
		)
		cab.CanCollide = false
	end

	-- Перила набережной
	for x = -340, 332, 24 do
		if math.abs(x - cx) > 26 then
			pole(x, 1.3, 256, 2, 0.35, COLORS.Pole, Enum.Material.Metal)
		end
	end
	local rail1 = box(0, 2.2, 256, 690, 0.25, 0.25, COLORS.Pole, Enum.Material.Metal)
	rail1.CanCollide = false
	local rail2 = box(0, 1.1, 256, 690, 0.25, 0.25, COLORS.Pole, Enum.Material.Metal)
	rail2.CanCollide = false

	-- Киоск мороженого
	local kx = -80
	box(kx, 3, 290, 9, 6, 8, COLORS.White)
	part(Vector3.new(10, 0.4, 3), CFrame.new(kx, 6.4, 286) * CFrame.Angles(math.rad(-24), 0, 0), COLORS.Booth)
	local kw = part(Vector3.new(7, 2.6, 0.3), CFrame.new(kx, 3.4, 285.9), COLORS.Glass, Enum.Material.Glass)
	kw.Transparency = 0.4
	local ksign = box(kx, 6.9, 286, 7, 1.2, 0.3, COLORS.Booth)
	surfaceText(ksign, "ICE CREAM", Enum.NormalId.Front)
	bench(kx - 12, 296, 90)
end

-- === УЛИЧНАЯ МЕБЕЛЬ И СВЕТИЛЬНИКИ ===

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

local function busStop(x: number, z: number)
	local model = newModel("BusStop")
	local function mpart(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
		local p = part(size, cf, color, material)
		p.Parent = model
		return p
	end
	mpart(Vector3.new(0.4, 6.4, 0.4), CFrame.new(x, 3.2, z), COLORS.Pole, Enum.Material.Metal)
	local sign = mpart(Vector3.new(2.4, 1.3, 0.2), CFrame.new(x, 6.6, z), Color3.fromRGB(40, 90, 160))
	surfaceText(sign, "BUS", Enum.NormalId.Front)
	mpart(Vector3.new(4.5, 0.35, 1.8), CFrame.new(x + 3, 0.95, z), COLORS.Trunk, Enum.Material.Wood)
	mpart(Vector3.new(4.5, 1.2, 0.3), CFrame.new(x + 3, 1.7, z - 0.8), COLORS.Trunk, Enum.Material.Wood)
end

-- Асфальтовый двор: спавн — таксопарк — выезд на дорогу (вместо бетонного пустыря)
local function buildForecourt()
	local apron = box(37, 0.14, -321, 58, 0.28, 62, COLORS.Asphalt, Enum.Material.Asphalt)
	apron.CanTouch = false
	-- направляющая разметка к стоянке
	for _, z in { -331, -321, -311 } do
		local line = part(Vector3.new(0.5, 0.06, 24), CFrame.new(44, 0.3, z), COLORS.Line, Enum.Material.SmoothPlastic)
		line.CanCollide = false
	end
end

local function buildStreetProps()
	busStop(16, -200)
	busStop(-16, 100)
	busStop(28, -20)
	busStop(-28, 60)

	for _, pos in { { 58, -232 }, { 92, -232 }, { 240, -70 }, { 268, -150 }, { 12, 150 } } do
		pole(pos[1], 1.9, pos[2], 3, 1.6, Color3.fromRGB(50, 80, 55), Enum.Material.Metal)
	end

	-- Почтовый ящик-колонна (пillar box)
	pole(28, 1.9, -186, 3.8, 1.7, COLORS.Booth, Enum.Material.Metal)
	local cap = disc(28, 3.9, -186, 0.5, 1.8, COLORS.Booth, Enum.Material.Metal)
	cap.CanCollide = false
	ball(28, 4.25, -186, 1, COLORS.Booth, Enum.Material.Metal)

	-- Гидранты
	for _, hpos in { { 13, -156 }, { -13, -96 }, { 13, 16 }, { -13, 116 } } do
		pole(hpos[1], 0.75, hpos[2], 1.5, 0.9, Color3.fromRGB(190, 50, 45), Enum.Material.Metal)
		local nub = box(hpos[1], 1.1, hpos[2], 1.7, 0.3, 0.3, Color3.fromRGB(190, 50, 45), Enum.Material.Metal)
		nub.CanCollide = false
		ball(hpos[1], 1.65, hpos[2], 0.7, Color3.fromRGB(190, 50, 45), Enum.Material.Metal)
	end

	-- Люки на дорогах
	for _, m in { { 0, -100 }, { 0, 60 }, { -140, -80 }, { 140, 40 }, { 60, 0 }, { -60, 0 } } do
		local mh = disc(m[1], 0.27, m[2], 0.08, 3, Color3.fromRGB(45, 45, 48), Enum.Material.Metal)
		mh.CanCollide = false
	end

	-- Деревья у тротуаров
	tree(22, -100)
	tree(-22, 20)
	tree(22, 160)
	tree(-22, -40)
	tree(150, -166)

	for _, pos in { { 20, -166 }, { 60, -166 }, { 100, -166 }, { -12, -110 }, { 20, 26 } } do
		box(pos[1], 0.9, pos[2], 5, 1.4, 2, COLORS.StoneDark, Enum.Material.Concrete)
		ball(pos[1], 2.2, pos[2], 2.6, Color3.fromRGB(70, 125, 60), Enum.Material.Grass)
		ball(pos[1] + 1.2, 1.9, pos[2], 1.8, Color3.fromRGB(85, 140, 70), Enum.Material.Grass)
	end
end

-- === УКАЗАТЕЛИ, СВЕТОФОРЫ, ПАРКОВКИ ===

-- Британский паб «The Black Cab»
local GOLD_PUB = Color3.fromRGB(250, 200, 60)

local function buildPub()
	local model = newModel("Pub")
	local function mpart(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
		local q = part(size, cf, color, material)
		q.Parent = model
		return q
	end

	local px, pz = 122, 48
	local brick = Color3.fromRGB(150, 78, 58)
	mpart(Vector3.new(18, 9, 14), CFrame.new(px, 4.5, pz), brick, Enum.Material.Brick)
	mpart(Vector3.new(18.8, 0.9, 14.8), CFrame.new(px, 9.4, pz), COLORS.Stone, Enum.Material.Concrete)
	local roofA =
		wedge(Vector3.new(19, 4, 15), CFrame.new(px, 11.5, pz), Color3.fromRGB(70, 65, 60), Enum.Material.Slate)
	roofA.Parent = model
	local roofB = wedge(
		Vector3.new(19, 4, 15),
		CFrame.new(px, 11.5, pz) * CFrame.Angles(0, math.rad(180), 0),
		Color3.fromRGB(70, 65, 60),
		Enum.Material.Slate
	)
	roofB.Parent = model

	local fascia = mpart(Vector3.new(17, 1.8, 0.5), CFrame.new(px, 8, pz - 7.05), Color3.fromRGB(24, 24, 26))
	surfaceText(fascia, "THE BLACK CAB", Enum.NormalId.Front, GOLD_PUB)
	local fasciaBack = mpart(Vector3.new(17, 1.8, 0.5), CFrame.new(px, 8, pz + 7.05), Color3.fromRGB(24, 24, 26))
	surfaceText(fasciaBack, "THE BLACK CAB", Enum.NormalId.Back, GOLD_PUB)

	for _, wx in { px - 5, px + 5 } do
		mpart(Vector3.new(5.5, 4, 0.35), CFrame.new(wx, 2.8, pz - 7.1), COLORS.White)
		local win = mpart(Vector3.new(4.7, 3.2, 0.3), CFrame.new(wx, 2.8, pz - 7.18), COLORS.Glass, Enum.Material.Glass)
		win.Transparency = 0.35
		local glow = mpart(
			Vector3.new(4.5, 3, 0.24),
			CFrame.new(wx, 2.8, pz - 7.24),
			Color3.fromRGB(255, 214, 130),
			Enum.Material.Neon
		)
		glow.Transparency = 0.55
		local light = Instance.new("PointLight")
		light.Range = 14
		light.Brightness = 0.8
		light.Color = Color3.fromRGB(255, 214, 130)
		light.Parent = glow
	end

	mpart(Vector3.new(3, 5.6, 0.4), CFrame.new(px, 2.8, pz - 7.12), Color3.fromRGB(45, 45, 50))
	for _, lx in { px - 8, px + 8 } do
		ball(lx, 4.4, pz - 7.4, 1, Color3.fromRGB(255, 214, 130), Enum.Material.Neon).Parent = model
	end
	mpart(
		Vector3.new(0.2, 0.2, 1.6),
		CFrame.new(px + 9.5, 6.8, pz - 7.9),
		Color3.fromRGB(24, 24, 26),
		Enum.Material.Metal
	).Parent =
		model
	local hboard = part(Vector3.new(2.6, 1, 0.18), CFrame.new(px + 9.5, 6.1, pz - 8.7), Color3.fromRGB(24, 24, 26))
	hboard.Parent = model
	surfaceText(hboard, "PUB", Enum.NormalId.Left, GOLD_PUB)
	surfaceText(hboard, "PUB", Enum.NormalId.Right, GOLD_PUB)

	mpart(Vector3.new(2, 3, 2), CFrame.new(px + 6, 12, pz + 3), brick, Enum.Material.Brick)
end

-- Двойные жёлтые линии у бордюров и знак «30»
local function buildRoadsideDetails()
	local yellow = Color3.fromRGB(220, 180, 40)
	for _, z in { -269.5, -271.6, 11.6, 13.7 } do
		local line = part(Vector3.new(620, 0.06, 0.4), CFrame.new(0, 0.28, z), yellow, Enum.Material.SmoothPlastic)
		line.CanCollide = false
	end

	for _, pos in { { 17, -146 }, { -17, 66 } } do
		pole(pos[1], 3.2, pos[2], 6.4, 0.35, COLORS.Pole, Enum.Material.Metal)
		local ring = disc(pos[1], 6.4, pos[2], 0.2, 2.4, Color3.fromRGB(200, 40, 40))
		ring.CanCollide = false
		local inner = disc(pos[1], 6.45, pos[2], 0.18, 1.9, Color3.fromRGB(245, 245, 245))
		inner.CanCollide = false
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 50
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = "30"
		label.TextColor3 = Color3.fromRGB(30, 30, 34)
		label.TextScaled = true
		label.Font = Enum.Font.GothamBlack
		label.Parent = gui
		gui.Parent = inner
	end
end

local function buildStreetSigns()
	for _, s in Config.City.StreetSigns do
		local model = newModel("StreetSign")
		local post = part(Vector3.new(0.3, 7, 0.3), CFrame.new(s.X, 3.5, s.Z), COLORS.Pole, Enum.Material.Metal)
		post.Parent = model
		local p1 = part(Vector3.new(3.6, 0.9, 0.15), CFrame.new(s.X, 6.8, s.Z), Color3.fromRGB(30, 45, 80))
		p1.Parent = model
		surfaceText(p1, s.A, Enum.NormalId.Front)
		surfaceText(p1, s.A, Enum.NormalId.Back)
		local p2 = part(Vector3.new(0.15, 0.9, 3.6), CFrame.new(s.X, 5.8, s.Z), Color3.fromRGB(30, 45, 80))
		p2.Parent = model
		surfaceText(p2, s.B, Enum.NormalId.Left)
		surfaceText(p2, s.B, Enum.NormalId.Right)
	end
end

local function buildTrafficLights()
	for _, t in Config.City.TrafficLights do
		local model = newModel("TrafficLight")
		local yaw = math.rad(t.Face)
		local base = CFrame.new(t.X, 0, t.Z) * CFrame.Angles(0, yaw, 0)

		local post = part(Vector3.new(0.5, 8, 0.5), base * CFrame.new(0, 4, 0), COLORS.Pole, Enum.Material.Metal)
		post.Parent = model
		local head = part(Vector3.new(1.4, 3.6, 1), base * CFrame.new(0, 9, 0), COLORS.Dark, Enum.Material.Metal)
		head.Parent = model

		local function bulb(offsetY: number, color: Color3): Part
			local b =
				part(Vector3.new(0.8, 0.8, 0.4), base * CFrame.new(0, 9 + offsetY, -0.6), color, Enum.Material.Neon)
			b.Parent = model
			b.CanCollide = false
			return b
		end
		table.insert(trafficLights, {
			red = bulb(1.2, Color3.fromRGB(200, 60, 60)),
			yellow = bulb(0, Color3.fromRGB(230, 200, 70)),
			green = bulb(-1.2, Color3.fromRGB(90, 200, 100)),
			phase = (t.Face == 0) and 0 or 5,
		})
	end
end

-- Припаркованные машины: реалистичные седаны, рабочие (посадка E или прыжком на крышу),
-- пустые — закреплены (не проваливаются и не тратят физику)
local carRegistry = {}

local function carDriveLoop()
	RunService.Heartbeat:Connect(function()
		for _, entry in carRegistry do
			local chassis, seat = entry.chassis, entry.seat
			local fwd = chassis.CFrame.LookVector
			local flat = Vector3.new(fwd.X, 0, fwd.Z)
			if flat.Magnitude < 0.01 then
				continue
			end
			flat = flat.Unit
			local speed = seat.Throttle * 34
			entry.linVel.PlaneVelocity = Vector2.new(flat.X * speed, flat.Z * speed)
			local fwdSpeed = chassis.AssemblyLinearVelocity:Dot(flat)
			local turnRate = math.rad(30) * math.min(1, math.abs(fwdSpeed) / 12)
			if fwdSpeed < -0.5 then
				turnRate = -turnRate
			end
			entry.angVel.AngularVelocity = Vector3.new(0, -seat.Steer * turnRate, 0)
		end
	end)
end
local carLoopStarted = false

local function parkedCar(x: number, z: number, yawDeg: number)
	local model = newModel("Car")
	local cf = CFrame.new(x, 0.3, z) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local color = CAR_COLORS[rng:NextInteger(1, #CAR_COLORS)]
	local dark = Color3.fromRGB(30, 30, 33)

	local chassis = Instance.new("Part")
	chassis.Size = Vector3.new(7.6, 1.3, 14.5)
	chassis.CFrame = cf * CFrame.new(0, 1.55, 0)
	chassis.Color = color
	chassis.Material = Enum.Material.SmoothPlastic
	chassis.Anchored = true
	chassis.CustomPhysicalProperties = PhysicalProperties.new(2.5, 0.5, 0.3)
	chassis.Parent = model
	model.PrimaryPart = chassis

	local function weldPart(
		size: Vector3,
		offset: CFrame,
		partColor: Color3,
		material: Enum.Material?,
		noCollide: boolean?
	): Part
		local p = Instance.new("Part")
		p.Size = size
		p.CFrame = cf:ToWorldSpace(offset)
		p.Color = partColor
		p.Material = material or Enum.Material.SmoothPlastic
		p.CanCollide = not noCollide
		p.Parent = model
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = chassis
		weld.Part1 = p
		weld.Parent = p
		return p
	end

	-- Силуэт седана: капот, стеклянная кабина, крыша, багажник
	weldPart(Vector3.new(7.2, 0.95, 4.4), CFrame.new(0, 2.1, -4.7), color)
	weldPart(Vector3.new(7.2, 0.85, 3.2), CFrame.new(0, 2.05, 5.4), color)
	weldPart(Vector3.new(6.6, 0.8, 5.4), CFrame.new(0, 2.9, 0.6), color)
	local roof = weldPart(Vector3.new(6.5, 0.35, 5.2), CFrame.new(0, 3.65, 0.6), color, nil, true)
	local windshield = weldPart(
		Vector3.new(6.4, 1.15, 0.24),
		CFrame.new(0, 3.05, -2.25) * CFrame.Angles(math.rad(-32), 0, 0),
		COLORS.Glass,
		Enum.Material.Glass,
		true
	)
	windshield.Transparency = 0.4
	local rearGlass = weldPart(
		Vector3.new(6.4, 1, 0.24),
		CFrame.new(0, 3.05, 3.35) * CFrame.Angles(math.rad(30), 0, 0),
		COLORS.Glass,
		Enum.Material.Glass,
		true
	)
	rearGlass.Transparency = 0.4
	for _, side in { -1, 1 } do
		local sg = weldPart(
			Vector3.new(0.2, 1, 4.6),
			CFrame.new(side * 3.3, 3.1, 0.6),
			COLORS.Glass,
			Enum.Material.Glass,
			true
		)
		sg.Transparency = 0.4
		weldPart(Vector3.new(0.5, 0.35, 0.35), CFrame.new(side * 3.9, 2.9, -1.9), dark, Enum.Material.Metal, true)
	end
	weldPart(Vector3.new(7.7, 0.6, 0.5), CFrame.new(0, 1.35, -7.3), dark)
	weldPart(Vector3.new(7.7, 0.6, 0.5), CFrame.new(0, 1.35, 7.3), dark)
	weldPart(Vector3.new(4.6, 0.5, 0.2), CFrame.new(0, 2.35, -7.05), dark, Enum.Material.Metal, true)
	weldPart(
		Vector3.new(1.5, 0.35, 0.15),
		CFrame.new(-2.4, 2.15, -7.16),
		Color3.fromRGB(255, 246, 214),
		Enum.Material.Neon,
		true
	)
	weldPart(
		Vector3.new(1.5, 0.35, 0.15),
		CFrame.new(2.4, 2.15, -7.16),
		Color3.fromRGB(255, 246, 214),
		Enum.Material.Neon,
		true
	)
	weldPart(
		Vector3.new(1.5, 0.35, 0.15),
		CFrame.new(-2.4, 2.15, 7.36),
		Color3.fromRGB(200, 60, 50),
		Enum.Material.Neon,
		true
	)
	weldPart(
		Vector3.new(1.5, 0.35, 0.15),
		CFrame.new(2.4, 2.15, 7.36),
		Color3.fromRGB(200, 60, 50),
		Enum.Material.Neon,
		true
	)
	weldPart(Vector3.new(2.6, 0.7, 0.12), CFrame.new(0, 1.7, 7.32), Color3.fromRGB(235, 235, 230), nil, true)
	for _, w in { { -3.7, -4.6 }, { 3.7, -4.6 }, { -3.7, 4.6 }, { 3.7, 4.6 } } do
		local arch = weldPart(Vector3.new(0.9, 0.7, 3), CFrame.new(w[1], 2.35, w[2]), dark, Enum.Material.Metal, true)
		local wheel = Instance.new("Part")
		wheel.Size = Vector3.new(0.8, 2.1, 2.1)
		wheel.CFrame = cf * CFrame.new(w[1] * 0.94, 1.15, w[2]) * CFrame.Angles(0, 0, math.rad(90))
		wheel.Color = Color3.fromRGB(26, 26, 28)
		wheel.CanCollide = false
		wheel.Parent = model
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = chassis
		weld.Part1 = wheel
		weld.Parent = wheel
	end

	-- Сиденье водителя и аркадный драйвер
	local seat = Instance.new("VehicleSeat")
	seat.Size = Vector3.new(2.4, 0.6, 2.4)
	seat.CFrame = cf * CFrame.new(-1.4, 2.75, 0.4)
	seat.Color = Color3.fromRGB(55, 58, 64)
	seat.Material = Enum.Material.Fabric
	seat.MaxSpeed = 0
	seat.Torque = 0
	seat.TurnSpeed = 0
	seat.HeadsUpDisplay = false
	seat.Parent = model
	local seatWeld = Instance.new("WeldConstraint")
	seatWeld.Part0 = chassis
	seatWeld.Part1 = seat
	seatWeld.Parent = seat

	local attachment = Instance.new("Attachment")
	attachment.Parent = chassis
	local linVel = Instance.new("LinearVelocity")
	linVel.Attachment0 = attachment
	linVel.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	linVel.RelativeTo = Enum.ActuatorRelativeTo.World
	linVel.PrimaryTangentAxis = Enum.NormalId.X
	linVel.SecondaryTangentAxis = Enum.NormalId.Z
	linVel.MaxForce = 50000
	linVel.PlaneVelocity = Vector2.zero
	linVel.Enabled = false
	linVel.Parent = chassis
	local angVel = Instance.new("AngularVelocityConstraint")
	angVel.Attachment0 = attachment
	angVel.RelativeTo = Enum.ActuatorRelativeTo.World
	angVel.MaxTorque = 35000
	angVel.AngularVelocity = Vector3.zero
	angVel.Enabled = false
	angVel.Parent = chassis

	local entry = { chassis = chassis, seat = seat, linVel = linVel, angVel = angVel }

	-- Посадка по E (подсказка на корпусе) или прыжком на крышу
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Сесть за руль"
	prompt.ObjectText = "Машина"
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = chassis
	prompt.Triggered:Connect(function(player)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 or seat.Occupant then
			return
		end
		character:PivotTo(seat.CFrame * CFrame.new(0, 3, 0))
		humanoid.Sit = true
		seat:Sit(humanoid)
	end)

	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occupant = seat.Occupant
		if occupant then
			local player = game:GetService("Players"):GetPlayerFromCharacter(occupant.Parent)
			if player then
				chassis.Anchored = false
				pcall(function()
					chassis:SetNetworkOwner(player)
				end)
				linVel.Enabled = true
				angVel.Enabled = true
				table.insert(carRegistry, entry)
				if not carLoopStarted then
					carLoopStarted = true
					carDriveLoop()
				end
			end
		else
			linVel.Enabled = false
			angVel.Enabled = false
			local index = table.find(carRegistry, entry)
			if index then
				table.remove(carRegistry, index)
			end
			chassis.AssemblyLinearVelocity = Vector3.zero
			chassis.AssemblyAngularVelocity = Vector3.zero
			task.delay(1, function()
				if not seat.Occupant and not chassis.Anchored then
					chassis.Anchored = true
				end
			end)
		end
	end)
end

local function buildParkedCars()
	for _, car in Config.City.ParkedCars do
		parkedCar(car.X, car.Z, car.Face)
	end
end

-- === СПАВН ===

-- === ОСВЕЩЕНИЕ ===

local function setupLighting()
	local Lighting = game:GetService("Lighting")
	Lighting.ClockTime = 15.2
	Lighting.Brightness = 2.3
	Lighting.GlobalShadows = true
	Lighting.Ambient = Color3.fromRGB(96, 92, 90)
	Lighting.OutdoorAmbient = Color3.fromRGB(118, 114, 108)
	Lighting.EnvironmentDiffuseScale = 0.65
	Lighting.EnvironmentSpecularScale = 0.5

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 24
	bloom.Threshold = 1.2
	bloom.Parent = Lighting

	local colorCorrection = Instance.new("ColorCorrectionEffect")
	colorCorrection.Saturation = 0.07
	colorCorrection.Contrast = 0.03
	colorCorrection.Parent = Lighting

	local sunRays = Instance.new("SunRaysEffect")
	sunRays.Intensity = 0.1
	sunRays.Spread = 0.7
	sunRays.Parent = Lighting

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.32
	atmosphere.Offset = 0.8
	atmosphere.Color = Color3.fromRGB(199, 199, 199)
	atmosphere.Decay = Color3.fromRGB(106, 112, 125)
	atmosphere.Glare = 0.2
	atmosphere.Haze = 1.4
	atmosphere.Parent = Lighting
end

-- === АНИМАЦИИ ГОРОДА ===

local TRAFFIC_CYCLE = 10

local function startCityAnimations()
	RunService.Heartbeat:Connect(function()
		local t = os.clock()

		for _, tl in trafficLights do
			local c = (t + tl.phase) % TRAFFIC_CYCLE
			local isGreen = c < 5
			local isYellow = c >= 5 and c < 6.2
			local isRed = c >= 6.2
			tl.green.Color = isGreen and Color3.fromRGB(90, 220, 110) or Color3.fromRGB(30, 60, 35)
			tl.yellow.Color = isYellow and Color3.fromRGB(250, 220, 90) or Color3.fromRGB(70, 62, 30)
			tl.red.Color = isRed and Color3.fromRGB(240, 70, 70) or Color3.fromRGB(70, 30, 30)
		end

		for _, b in beacons do
			local on = math.floor((t + b.phase) / 0.7) % 2 == 0
			b.globe.Transparency = on and 0 or 0.7
		end

		for _, hand in clockHands do
			local angle = (t * hand.speed) % (2 * math.pi)
			hand.part.CFrame = hand.base * CFrame.Angles(0, 0, angle) * CFrame.new(0, hand.len / 2, 0)
		end

		-- Голуби: прыжки с параболой и клюющие паузы
		for _, pg in pigeons do
			if pg.hopLeft > 0 then
				pg.hopLeft -= dt
				local hopDur = 0.45
				local alpha = 1 - math.clamp(pg.hopLeft / hopDur, 0, 1)
				local pos = pg.from:Lerp(pg.to, alpha)
				local y = 0.6 + 1.1 * math.sin(math.pi * alpha)
				pg.body.CFrame = CFrame.new(pos.X, y, pos.Z) * CFrame.Angles(0, pg.yaw, 0)
				pg.head.CFrame = pg.body.CFrame * CFrame.new(0, 0.35, -0.35)
			else
				pg.timer -= dt
				local peck = math.sin(t * 5 + pg.timer) > 0.55
				local baseCF = CFrame.new(pg.to.X, 0.6, pg.to.Z) * CFrame.Angles(0, pg.yaw, 0)
				pg.body.CFrame = baseCF
				pg.head.CFrame = baseCF
					* CFrame.new(0, peck and 0.12 or 0.35, peck and -0.5 or -0.35)
					* CFrame.Angles(peck and math.rad(50) or 0, 0, 0)
				if pg.timer <= 0 then
					pg.yaw = rng:NextNumber(0, math.pi * 2)
					local dist = rng:NextNumber(1.5, 3)
					local dir = Vector3.new(-math.sin(pg.yaw), 0, -math.cos(pg.yaw))
					local target = pg.to + dir * dist
					-- держимся в зоне площади у фонтана
					target = Vector3.new(math.clamp(target.X, 60, 95), 0.6, math.clamp(target.Z, -215, -190))
					pg.from = pg.to
					pg.to = target
					pg.hopLeft = 0.45
					pg.timer = rng:NextNumber(1, 3)
				end
			end
		end
	end)
end

-- === СБОРКА ===

function City.Build()
	if cityModel then
		return cityModel
	end

	City.Errors = {}
	cityModel = Instance.new("Model")
	cityModel.Name = "London"
	cityModel.Parent = workspace -- парентим сразу: даже частичный город лучше пустоты

	local builders = {
		{ "ground", buildGround },
		{ "roads", buildRoads },
		{ "bridge", buildBridge },
		{ "sidewalks", buildSidewalks },
		{ "crosswalks", buildCrosswalks },
		{ "business", buildBusiness },
		{ "shops", buildShops },
		{ "center", buildCenter },
		{ "park", buildPark },
		{ "oldtown", buildOldTown },
		{ "residential", buildResidential },
		{ "southbank", buildSouthBank },
		{ "lights", buildStreetlights },
		{ "forecourt", buildForecourt },
		{ "props", buildStreetProps },
		{ "pub", buildPub },
		{ "roadside", buildRoadsideDetails },
		{ "signs", buildStreetSigns },
		{ "traffic", buildTrafficLights },
		{ "cars", buildParkedCars },
		{ "lighting", setupLighting },
	}
	for _, b in builders do
		local ok, err = pcall(b[2])
		if not ok then
			warn("[City] " .. b[1] .. " error: " .. tostring(err))
			table.insert(City.Errors, b[1] .. ": " .. tostring(err))
		end
	end

	startCityAnimations()
	return cityModel
end

return City
