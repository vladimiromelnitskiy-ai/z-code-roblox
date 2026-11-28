-- Каркас и детали города: местность, дороги с тротуарами и зебрами,
-- детализированные здания (офисы, террасы, витрины, ратуша с часами),
-- уличная мебель, светофоры и маячки Белиша, парк, набережная.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local rng = Random.new(42)

local City = {}

local cityModel

-- Анимируемые объекты
local trafficLights: { { red: Part, yellow: Part, green: Part, phase: number, head: Part, redLight: PointLight, yellowLight: PointLight, greenLight: PointLight } } = {}
type FlowCar = { model: Model, x: number, z: number, dir: number, speed: number }
local flowCars: { FlowCar } = {}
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
	-- Русло на той же плоскости, что берег: верх на 0, провала нет
	box(0, -2, (riverNear + riverFar) / 2, C.MapSize, 4, riverFar - riverNear, COLORS.Grass, Enum.Material.Grass)

	local water =
		box(0, 0.08, (riverNear + riverFar) / 2, C.MapSize, 0.1, riverFar - riverNear, COLORS.Water, Enum.Material.Water)
	water.Transparency = 0.45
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
		paintLine(x, 0.5, z0 + dir * (i * step + dashLen / 2), 0.45, dashLen)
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
		-- Отрезки между поперечными дорогами, чтобы полотна не лежали друг в друге
		local segs = freeSegments(C.HorizontalRoadsZ, -half, z1, C.RoadWidth / 2 + 0.6)
		for _, s in segs do
			local len = s[2] - s[1]
			if len > 4 then
				box(x, 0.08, (s[1] + s[2]) / 2, w, 0.36, len, COLORS.Asphalt, Enum.Material.Asphalt)
				if x == C.BridgeX then
					dashLine(x, s[1] + 2, s[2] - 2)
				else
					paintLine(x, 0.5, (s[1] + s[2]) / 2, 0.45, len - 2)
				end
			end
		end
	end
	local southFrom, southTo = C.River.Far, half
	box(C.BridgeX, 0.05, (southFrom + southTo) / 2, w, 0.4, southTo - southFrom, COLORS.Asphalt, Enum.Material.Asphalt)
	dashLine(C.BridgeX, southFrom, southTo)

	-- Горизонтальные дороги — сплошное общее полотно (базой, верх 0.24),
	-- вертикальные ложатся сверху (верх 0.25): никаких стыков и провалов
	for _, z in C.HorizontalRoadsZ do
		box(0, 0.05, z, C.MapSize, 0.38, w, COLORS.Asphalt, Enum.Material.Asphalt)
		paintLine(0, 0.48, z, C.MapSize, 0.45)
	end

	-- Углы перекрёстка залиты асфальтом шире полосы, бордюр сюда не заходит
	local clear = C.IntersectionClear or 22
	local roadHalf = w / 2
	local span = clear - roadHalf - 0.3
	local mid = roadHalf + 0.15 + span / 2
	for _, vx in C.VerticalRoadsX do
		for _, hz in C.HorizontalRoadsZ do
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					box(vx + sx * mid, 0.08, hz + sz * mid, span, 0.36, span, COLORS.Asphalt, Enum.Material.Asphalt)
				end
			end
		end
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
	paintLine(C.BridgeX, 0.5, zc, 0.45, deckLen)

	local railX = C.BridgeWidth / 2 - 0.6
	box(C.BridgeX - railX, 1.8, zc, 0.8, 3, deckLen, COLORS.StoneDark, Enum.Material.Concrete)
	box(C.BridgeX + railX, 1.8, zc, 0.8, 3, deckLen, COLORS.StoneDark, Enum.Material.Concrete)

	for _, zz in { zc - 18, zc + 18 } do
		for _, xx in { C.BridgeX - 10, C.BridgeX + 10 } do
			pole(xx, -3.4, zz, 6, 3, COLORS.Concrete, Enum.Material.Concrete)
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
	local clear = C.IntersectionClear or 22
	local off = C.RoadWidth / 2 + 3

	for _, x in C.VerticalRoadsX do
		local segs = freeSegments(C.HorizontalRoadsZ, -half, C.River.Near - 6, clear)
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
		local segs = freeSegments(C.VerticalRoadsX, -half, half, clear)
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

	-- Углы не застраиваем: там асфальтовый карман, чтобы поворот не цеплял бордюр
end

-- Зебры на всех перекрёстках + маячки Белиша на главном проспекте
local function buildCrosswalks()
	local C = Config.City

	for _, vx in C.VerticalRoadsX do
		for _, hz in C.HorizontalRoadsZ do
			for _, dx in { -6, 0, 6 } do
				local p = part(
					Vector3.new(2.2, 0.04, 8),
					CFrame.new(vx + dx, 0.46, hz - ((C.IntersectionClear or 22) - 6)),
					COLORS.Line,
					Enum.Material.SmoothPlastic
				)
				p.CanCollide = false
			end
		end
	end

	for _, z in C.BelishaZebras do
		for _, side in { -28, 28 } do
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

	local wallT = 1
	local lobbyH = 9
	local doorW = math.min(6, w - 4)
	mpart(Vector3.new(w - 2, 0.35, d - 2), CFrame.new(x, 0.25, z), Color3.fromRGB(170, 166, 156), Enum.Material.Marble)
	if h > lobbyH + 4 then
		mpart(Vector3.new(w - 1.2, h - lobbyH, d - 1.2), CFrame.new(x, lobbyH + (h - lobbyH) / 2, z), wall, Enum.Material.Concrete)
	end
	mpart(Vector3.new(w, lobbyH, wallT), CFrame.new(x, lobbyH / 2, z + d / 2 - wallT / 2), wall, Enum.Material.Concrete)
	mpart(Vector3.new(wallT, lobbyH, d), CFrame.new(x - w / 2 + wallT / 2, lobbyH / 2, z), wall, Enum.Material.Concrete)
	mpart(Vector3.new(wallT, lobbyH, d), CFrame.new(x + w / 2 - wallT / 2, lobbyH / 2, z), wall, Enum.Material.Concrete)
	local frontZ = z - d / 2 + wallT / 2
	local sideW = (w - doorW) / 2
	mpart(Vector3.new(sideW, lobbyH, wallT), CFrame.new(x - doorW / 2 - sideW / 2, lobbyH / 2, frontZ), wall, Enum.Material.Concrete)
	mpart(Vector3.new(sideW, lobbyH, wallT), CFrame.new(x + doorW / 2 + sideW / 2, lobbyH / 2, frontZ), wall, Enum.Material.Concrete)
	mpart(Vector3.new(doorW, 1.2, wallT), CFrame.new(x, 8.4, frontZ), wall, Enum.Material.Concrete)
	local leaf = mpart(
		Vector3.new(2.6, 7.4, 0.16),
		CFrame.new(x - 1.8, 3.9, frontZ - 1.1) * CFrame.Angles(0, math.rad(-65), 0),
		COLORS.Dark,
		Enum.Material.Glass
	)
	leaf.Transparency = 0.35
	leaf.CanCollide = false
	leaf.CanTouch = false
	local sign = mpart(Vector3.new(doorW + 1, 1.1, 0.2), CFrame.new(x, 7.2, frontZ - 0.4), Color3.fromRGB(28, 32, 40))
	surfaceText(sign, "ОФИС", Enum.NormalId.Front, Color3.fromRGB(240, 220, 140))
	mpart(Vector3.new(math.min(6, w - 6), 3, 1.2), CFrame.new(x, 1.7, z + d * 0.2), COLORS.StoneDark, Enum.Material.Wood)
	local bulb = mpart(Vector3.new(1.2, 0.3, 1.2), CFrame.new(x, 7.6, z), Color3.fromRGB(255, 226, 186), Enum.Material.Neon)
	local lobbyLight = Instance.new("PointLight")
	lobbyLight.Range = 18
	lobbyLight.Brightness = 1.1
	lobbyLight.Color = Color3.fromRGB(255, 226, 186)
	lobbyLight.Parent = bulb

	local floors = math.max(1, math.floor((h - lobbyH) / 7))
	for i = 1, floors do
		local y = lobbyH + 4 + (i - 1) * 7
		if y < h - 2 then
			windowBand(CFrame.new(x, y, z - d / 2 - 0.15), w, 2)
			windowBand(CFrame.new(x, y, z + d / 2 + 0.15) * CFrame.Angles(0, math.rad(180), 0), w, 0)
			windowBand(CFrame.new(x - w / 2 - 0.15, y, z) * CFrame.Angles(0, math.rad(90), 0), d, 0)
			windowBand(CFrame.new(x + w / 2 + 0.15, y, z) * CFrame.Angles(0, math.rad(-90), 0), d, 0)
		end
	end
	local winW = math.max(2, sideW - 2)
	local lobbyWin = mpart(
		Vector3.new(winW, 3.2, 0.2),
		CFrame.new(x + doorW / 2 + sideW / 2, 3.4, frontZ - 0.2),
		COLORS.Glass,
		Enum.Material.Glass
	)
	lobbyWin.Transparency = 0.4
	lobbyWin.CanCollide = false
	lobbyWin.CanTouch = false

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
	-- Центры внутри кварталов, с запасом до кромки дороги (ширина 24)
	local cols = { { x = -330, maxW = 26 }, { x = -210, maxW = 36 }, { x = -96, maxW = 26 } }
	local rows = { { z = -330, maxD = 26 }, { z = -200, maxD = 34 } }
	local tallest = 0

	local specs = {}
	for _, col in cols do
		for _, row in rows do
			local h = rng:NextInteger(24, 64)
			tallest = math.max(tallest, h)
			table.insert(specs, {
				x = col.x,
				z = row.z,
				w = rng:NextInteger(16, col.maxW),
				d = rng:NextInteger(16, row.maxD),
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
	local hw, hd, gap = 10, 11, 20
	local frontSign = facesSouth and 1 or -1
	local zc = facesSouth and (zBack + hd / 2) or (zBack - hd / 2)
	local function houseX(i: number): number
		return x0 + hw / 2 + i * (hw + gap)
	end

	local function mpart(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
		local p = part(size, cf, color, material)
		p.Parent = model
		return p
	end

	-- Георгианский таунхаус: 4 этажа, штукатурный фасад, парапет
	local stucco = Color3.fromRGB(214, 206, 190)
	local brick = BRICKS[rng:NextInteger(1, #BRICKS)]
	local H = 15
	for i = 0, count - 1 do
		local hx = houseX(i)
		mpart(Vector3.new(hw - 1, 3.6, hd - 0.4), CFrame.new(hx, 1.85, zc), brick, Enum.Material.Brick)
		mpart(
			Vector3.new(hw - 1, H - 4.3, hd - 0.4),
			CFrame.new(hx, 4.2 + (H - 4.3) / 2, zc),
			stucco,
			Enum.Material.SmoothPlastic
		)
		for _, bandY in { 4.05, 7.6, 11.2 } do
			mpart(
				Vector3.new(hw - 1.4, 0.22, 0.22),
				CFrame.new(hx, bandY, zc + frontSign * (hd / 2 + 0.15)),
				COLORS.Stone,
				Enum.Material.Concrete
			)
		end
		mpart(
			Vector3.new(hw - 0.4, 0.45, hd - 0.2),
			CFrame.new(hx, H + 0.4, zc),
			COLORS.Stone,
			Enum.Material.Concrete
		)
		mpart(
			Vector3.new(hw + 0.2, 1.1, 0.5),
			CFrame.new(hx, H + 1.3, zc + frontSign * (hd / 2 + 0.4)),
			stucco
		)
	end

	local front = zc + frontSign * (hd / 2 + 0.05)

	for i = 0, count - 1 do
		local hx = houseX(i)

		-- Парадная дверь с фрамугой-полукругом и портиком
		local doorColor = DOOR_COLORS[rng:NextInteger(1, #DOOR_COLORS)]
		mpart(Vector3.new(3.4, 8.6, 0.28), CFrame.new(hx - hw * 0.22, 4.5, front + frontSign * 0.28), COLORS.White)
		mpart(Vector3.new(2.4, 7.6, 0.22), CFrame.new(hx - hw * 0.22, 4.1, front + frontSign * 0.48), doorColor)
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
			local cx = houseX(i)
			mpart(Vector3.new(1.6, 3.4, 1.6), CFrame.new(cx, H + 1.8, zc), brick, Enum.Material.Brick)
			local pot = pole(cx, H + 3.6, zc, 1.8, 1, COLORS.Roof, Enum.Material.Slate)
			pot.Parent = model
		end
	end

	-- Булыжная дорожка перед домами
	local pathZ = front + frontSign * 2.6
	for i = 0, count - 1 do
		mpart(
			Vector3.new(hw - 1, 0.3, 3.6),
			CFrame.new(houseX(i), 0.15, pathZ),
			COLORS.Cobble,
			Enum.Material.Cobblestone
		)
	end
end

local function buildOldTown()
	terraceRow(32, 24, 2, true)
	terraceRow(32, 108, 2, false)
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
	local rowW = sw * count
	local midX = x0 + rowW / 2
	local height = 14
	local depth = 16
	local midZ = zBack + depth / 2
	local wallT = 0.8
	part(Vector3.new(rowW - 2, 0.35, depth - 2), CFrame.new(midX, 0.25, midZ), Color3.fromRGB(186, 176, 160), Enum.Material.WoodPlanks)
	part(Vector3.new(rowW, height, wallT), CFrame.new(midX, height / 2, zBack + wallT / 2), brick, Enum.Material.Brick)
	part(Vector3.new(wallT, height, depth), CFrame.new(x0 + wallT / 2, height / 2, midZ), brick, Enum.Material.Brick)
	part(Vector3.new(wallT, height, depth), CFrame.new(x0 + rowW - wallT / 2, height / 2, midZ), brick, Enum.Material.Brick)
	part(
		Vector3.new(rowW + 1, 0.8, depth + 1),
		CFrame.new(midX, height + 0.3, midZ),
		COLORS.Stone,
		Enum.Material.Concrete
	)

	for i, shop in SHOPS do
		local cx = x0 + sw * (i - 0.5)

		local fascia = part(Vector3.new(sw - 0.6, 1.6, 0.35), CFrame.new(cx, 11.2, front + 0.15), shop.color)
		surfaceText(fascia, shop.name, Enum.NormalId.Front)
		surfaceText(fascia, shop.name, Enum.NormalId.Back)

		local winX = cx - 2.4
		part(Vector3.new(5.2, 4, 0.28), CFrame.new(winX, 4.2, front + 0.1), COLORS.White)
		local g = part(Vector3.new(4.4, 3.2, 0.18), CFrame.new(winX, 4.2, front + 0.22), COLORS.Glass, Enum.Material.Glass)
		g.Transparency = 0.35
		g.CanCollide = false
		part(Vector3.new(5.4, 0.35, 0.5), CFrame.new(winX, 2.1, front + 0.28), COLORS.Stone, Enum.Material.Concrete)

		local doorX = cx + 3.2
		local pierL = part(Vector3.new(0.4, 8.2, 0.5), CFrame.new(doorX - 2, 4.3, front), brick, Enum.Material.Brick)
		local pierR = part(Vector3.new(0.4, 8.2, 0.5), CFrame.new(doorX + 2, 4.3, front), brick, Enum.Material.Brick)
		pierL.Name = "DoorJamb"
		pierR.Name = "DoorJamb"
		part(Vector3.new(4.4, 2.4, 0.5), CFrame.new(doorX, 9.6, front), brick, Enum.Material.Brick)
		local doorLeaf = part(Vector3.new(3.4, 7.6, 0.16), CFrame.new(doorX - 1.5, 4, front + 0.7) * CFrame.Angles(0, math.rad(65), 0), shop.color)
		doorLeaf.CanCollide = false
		doorLeaf.CanTouch = false
		local counter = part(Vector3.new(7, 3.1, 1.6), CFrame.new(cx, 1.7, front - 5.5), shop.color, Enum.Material.Wood)
		part(Vector3.new(6.2, 5.2, 0.45), CFrame.new(cx - 1.2, 2.8, zBack + 1.3), Color3.fromRGB(92, 70, 52), Enum.Material.Wood)
		local goods = part(Vector3.new(5.2, 0.35, 0.3), CFrame.new(cx - 1.2, 4.2, zBack + 1.55), shop.color)
		goods.CanCollide = false
		local mat = part(Vector3.new(3.2, 0.06, 3.4), CFrame.new(doorX, 0.5, front - 2.2), Color3.fromRGB(120, 96, 72))
		mat.CanCollide = false
		local bulb = part(Vector3.new(1.2, 0.3, 1.2), CFrame.new(cx, 12.4, front - 5), Color3.fromRGB(255, 230, 190), Enum.Material.Neon)
		local shopLight = Instance.new("PointLight")
		shopLight.Range = 16
		shopLight.Brightness = 1.1
		shopLight.Color = Color3.fromRGB(255, 226, 186)
		shopLight.Parent = bulb

		local awning = part(
			Vector3.new(sw - 1.6, 0.25, 2.4),
			CFrame.new(cx, 9.3, front + 1.5) * CFrame.Angles(math.rad(-18), 0, 0),
			COLORS.Booth
		)
		awning.CanCollide = false
		local stripe = part(
			Vector3.new(sw - 5.4, 0.25, 2.2),
			CFrame.new(cx, 9.5, front + 1.6) * CFrame.Angles(math.rad(-18), 0, 0),
			COLORS.White
		)
		stripe.CanCollide = false

		ball(winX, 1.9, front + 1.4, 1.1, FLOWERS[rng:NextInteger(1, #FLOWERS)])
		part(Vector3.new(1.4, 1.8, 1.1), CFrame.new(winX + 1.2, 2.2, front + 1.6), COLORS.Booth, Enum.Material.Wood)

		part(Vector3.new(0.8, 8, 0.6), CFrame.new(cx + sw / 2, 4.5, front + 0.2), COLORS.White)

		-- Вывеска-кронштейн, висящая поперёк тротуара
		part(Vector3.new(0.2, 0.2, 1.6), CFrame.new(cx + 2.4, 8.6, front + 0.9), shop.color, Enum.Material.Metal)
		local hboard = part(Vector3.new(2.6, 1, 0.18), CFrame.new(cx + 2.4, 9.4, front + 1.7), shop.color)
		hboard.CanCollide = false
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
	-- Оболочка ратуши: с юга проём между колоннами, внутрь можно зайти
	local thW, thH, thD, thT = 70, 26, 22, 1.2
	local doorW, doorClear = 8, 10
	mpart(Vector3.new(thW - 2, 0.5, thD - 2), CFrame.new(hx, 1.15, hz), COLORS.Stone, Enum.Material.Marble)
	mpart(Vector3.new(thW, 1.1, thD), CFrame.new(hx, 26.4, hz), COLORS.Stone, Enum.Material.Concrete)
	mpart(Vector3.new(thT, thH, thD), CFrame.new(hx - thW / 2 + thT / 2, 13.9, hz), COLORS.Stone, Enum.Material.Concrete)
	mpart(Vector3.new(thT, thH, thD), CFrame.new(hx + thW / 2 - thT / 2, 13.9, hz), COLORS.Stone, Enum.Material.Concrete)
	mpart(Vector3.new(thW, thH, thT), CFrame.new(hx, 13.9, hz - thD / 2 + thT / 2), COLORS.Stone, Enum.Material.Concrete)
	local southZ = hz + thD / 2 - thT / 2
	local sideW = (thW - doorW) / 2
	mpart(Vector3.new(sideW, thH, thT), CFrame.new(hx - doorW / 2 - sideW / 2, 13.9, southZ), COLORS.Stone, Enum.Material.Concrete)
	mpart(Vector3.new(sideW, thH, thT), CFrame.new(hx + doorW / 2 + sideW / 2, 13.9, southZ), COLORS.Stone, Enum.Material.Concrete)
	mpart(
		Vector3.new(doorW, thH - doorClear, thT),
		CFrame.new(hx, 0.9 + doorClear + (thH - doorClear) / 2, southZ),
		COLORS.Stone,
		Enum.Material.Concrete
	)
	local hallLight = mpart(Vector3.new(2, 0.4, 2), CFrame.new(hx, 24, hz), Color3.fromRGB(255, 236, 200), Enum.Material.Neon)
	local lamp = Instance.new("PointLight")
	lamp.Range = 40
	lamp.Brightness = 1.4
	lamp.Color = Color3.fromRGB(255, 236, 200)
	lamp.Parent = hallLight
	for _, sx in { -16, 16 } do
		mpart(Vector3.new(6, 0.35, 1.6), CFrame.new(hx + sx, 2.3, hz - 2), COLORS.Trunk, Enum.Material.Wood)
		mpart(Vector3.new(6, 1.4, 0.3), CFrame.new(hx + sx, 3.1, hz - 2.7), COLORS.Trunk, Enum.Material.Wood)
	end
	local notice = mpart(Vector3.new(6, 3.2, 0.3), CFrame.new(hx, 5, hz - 8), Color3.fromRGB(48, 56, 64), Enum.Material.Wood)
	surfaceText(notice, "COUNCIL", Enum.NormalId.Front, Color3.fromRGB(240, 220, 160))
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
	local lawn = disc(
		x,
		0.18,
		z,
		0.22,
		rng:NextNumber(11, 15),
		Color3.fromRGB(74, 148, 68),
		Enum.Material.Grass
	)
	lawn.CanCollide = false
	local h = rng:NextNumber(6, 9)
	pole(x, h / 2 + 0.2, z, h, 1.5, COLORS.Trunk, Enum.Material.Wood)
	ball(x, h + 1.6, z, rng:NextNumber(7, 9.5), LEAF_COLORS[rng:NextInteger(1, #LEAF_COLORS)], Enum.Material.Grass)
	ball(
		x + 1.8,
		h + 0.4,
		z + 1.2,
		rng:NextNumber(4.5, 6.5),
		LEAF_COLORS[rng:NextInteger(1, #LEAF_COLORS)],
		Enum.Material.Grass
	)
	ball(
		x - 1.5,
		h + 0.2,
		z - 1.3,
		rng:NextNumber(4, 5.5),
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
	-- Дворы между дорогами: колонка x=-260 раньше стояла на проезжей части
	-- Одна колонка на квартал. Шаг по Z больше дома, чтобы корпуса не сходились.
	local plots = {}
	for _, x in { -320, -210, -70 } do
		for _, z in { -112, -78, -44, 32, 66, 100 } do
			table.insert(plots, { x, z })
		end
	end
	local looks = {
		{ wall = Color3.fromRGB(186, 92, 70), roof = Color3.fromRGB(92, 70, 58), h = 8 },
		{ wall = Color3.fromRGB(214, 206, 190), roof = Color3.fromRGB(68, 76, 86), h = 11 },
		{ wall = Color3.fromRGB(150, 78, 58), roof = Color3.fromRGB(54, 50, 48), h = 9 },
		{ wall = Color3.fromRGB(228, 216, 196), roof = Color3.fromRGB(120, 48, 44), h = 10 },
	}
	for index, p in plots do
		local look = looks[(index - 1) % #looks + 1]
		local hx, hz = p[1], p[2]
		box(hx, 0.16, hz, 14, 0.2, 14, Color3.fromRGB(86, 140, 72), Enum.Material.Grass)
		box(hx, 0.42, hz - 7, 14, 0.28, 0.4, COLORS.StoneDark, Enum.Material.Brick)
		box(hx, 0.42, hz + 7, 14, 0.28, 0.4, COLORS.StoneDark, Enum.Material.Brick)
		box(hx - 7, 0.42, hz, 0.4, 0.28, 14, COLORS.StoneDark, Enum.Material.Brick)
		box(hx + 7, 0.42, hz, 0.4, 0.28, 14, COLORS.StoneDark, Enum.Material.Brick)

		local body = box(hx, look.h / 2 + 0.35, hz, 8, look.h, 10, look.wall, Enum.Material.Brick)
		body.CastShadow = true
		local roof = box(hx, look.h + 0.95, hz, 8.6, 0.4, 10.6, look.roof, Enum.Material.Slate)
		roof.CastShadow = true
		local door = box(hx - 1.5, 4.3, hz - 5.35, 2.4, 8.2, 0.24, Color3.fromRGB(48, 36, 30), Enum.Material.Wood)
		door.CastShadow = true
		local window = box(hx + 1.8, look.h * 0.62, hz - 5.28, 2.2, 2.4, 0.16, Color3.fromRGB(190, 220, 230), Enum.Material.Glass)
		window.Transparency = 0.35
		window.CastShadow = false
		local glow = Instance.new("PointLight")
		glow.Range = 12
		glow.Brightness = 0.55
		glow.Color = Color3.fromRGB(255, 214, 160)
		glow.Parent = window
		if index % 2 == 0 then
			box(hx + 2.4, look.h + 2.2, hz + 2, 1.2, 2.6, 1.2, look.wall, Enum.Material.Brick)
		end
		pole(hx + 4.2, 2.2, hz + 4.2, 3.2, 0.5, COLORS.Trunk, Enum.Material.Wood)
		local crown = ball(hx + 4.2, 4.4, hz + 4.2, 3.2, Color3.fromRGB(70, 130, 62), Enum.Material.Grass)
		crown.CastShadow = true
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
	light.Range = 36
	light.Brightness = 2.1
	light.Color = COLORS.Lamp
	light.Parent = lamp
end

local function buildStreetlights()
	for z = -330, 180, 66 do
		streetlight(-18, z)
		streetlight(18, z)
	end
	for _, pos in { { 24, -250 }, { 110, -300 }, { 40, -218 }, { 110, -218 }, { 158, -80 }, { -158, -80 }, { 158, 60 }, { -158, 60 }, { 210, -170 }, { -210, -80 } } do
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
	-- Только подход к дверям. Плита не заходит в здание и не перекрывает проём.
	local apron = box(44, 0.2, -294, 28, 0.16, 16, COLORS.Asphalt, Enum.Material.Asphalt)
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

	local px, pz = 100, 64
	local brick = Color3.fromRGB(150, 78, 58)
	local pubW, pubH, pubD, pubT = 22, 14, 18, 0.8
	mpart(Vector3.new(pubW - 2, 0.4, pubD - 2), CFrame.new(px, 0.3, pz), Color3.fromRGB(92, 64, 48), Enum.Material.WoodPlanks)
	mpart(Vector3.new(pubW, pubH, pubT), CFrame.new(px, pubH / 2, pz + pubD / 2 - pubT / 2), brick, Enum.Material.Brick)
	mpart(Vector3.new(pubT, pubH, pubD), CFrame.new(px - pubW / 2 + pubT / 2, pubH / 2, pz), brick, Enum.Material.Brick)
	mpart(Vector3.new(pubT, pubH, pubD), CFrame.new(px + pubW / 2 - pubT / 2, pubH / 2, pz), brick, Enum.Material.Brick)
	local frontZ = pz - pubD / 2 + pubT / 2
	local pubDoorW, pubDoorH = 6, 9
	local pubSide = (pubW - pubDoorW) / 2
	mpart(Vector3.new(pubSide, pubH, pubT), CFrame.new(px - pubDoorW / 2 - pubSide / 2, pubH / 2, frontZ), brick, Enum.Material.Brick)
	mpart(Vector3.new(pubSide, pubH, pubT), CFrame.new(px + pubDoorW / 2 + pubSide / 2, pubH / 2, frontZ), brick, Enum.Material.Brick)
	mpart(Vector3.new(pubDoorW, pubH - pubDoorH, pubT), CFrame.new(px, pubDoorH + (pubH - pubDoorH) / 2, frontZ), brick, Enum.Material.Brick)
	mpart(Vector3.new(pubW + 0.6, 0.7, pubD + 0.6), CFrame.new(px, pubH + 0.4, pz), COLORS.Stone, Enum.Material.Concrete)
	local bar = mpart(Vector3.new(10, 3.4, 2.2), CFrame.new(px, 1.9, pz + 2), Color3.fromRGB(72, 48, 36), Enum.Material.Wood)
	for _, sx in { -3.2, 0, 3.2 } do
		local stool = mpart(Vector3.new(1.1, 1.6, 1.1), CFrame.new(px + sx, 1, pz - 0.2), Color3.fromRGB(42, 32, 28), Enum.Material.Wood)
		stool.CanCollide = false
		local bottle = mpart(Vector3.new(0.25, 0.7, 0.25), CFrame.new(px + sx, 3.9, pz + 2), Color3.fromRGB(160, 40, 48), Enum.Material.Glass)
		bottle.Transparency = 0.25
		bottle.CanCollide = false
	end
	local rug = mpart(Vector3.new(4, 0.06, 5), CFrame.new(px, 0.55, pz - 5), Color3.fromRGB(92, 28, 32))
	rug.CanCollide = false
	local pendant = mpart(Vector3.new(1.4, 0.4, 1.4), CFrame.new(px, 11.5, pz - 2), Color3.fromRGB(255, 196, 120), Enum.Material.Neon)
	local pubLight = Instance.new("PointLight")
	pubLight.Range = 22
	pubLight.Brightness = 1.2
	pubLight.Color = Color3.fromRGB(255, 186, 110)
	pubLight.Parent = pendant
	local roofA =
		wedge(Vector3.new(22, 5, 18), CFrame.new(px, 19.2, pz), Color3.fromRGB(70, 65, 60), Enum.Material.Slate)
	roofA.Parent = model
	local roofB = wedge(
		Vector3.new(19, 4, 15),
		CFrame.new(px, 19.2, pz) * CFrame.Angles(0, math.rad(180), 0),
		Color3.fromRGB(70, 65, 60),
		Enum.Material.Slate
	)
	roofB.Parent = model

	local fascia = mpart(Vector3.new(20, 1.8, 0.4), CFrame.new(px, 13.4, pz - 9.35), Color3.fromRGB(24, 24, 26))
	surfaceText(fascia, "THE BLACK CAB", Enum.NormalId.Front, GOLD_PUB)
	local fasciaBack = mpart(Vector3.new(20, 1.8, 0.4), CFrame.new(px, 13.4, pz + 9.35), Color3.fromRGB(24, 24, 26))
	surfaceText(fasciaBack, "THE BLACK CAB", Enum.NormalId.Back, GOLD_PUB)

	for _, wx in { px - 7.5, px + 7.5 } do
		mpart(Vector3.new(4.6, 5, 0.22), CFrame.new(wx, 8.2, pz - 9.28), COLORS.White)
		local win = mpart(Vector3.new(3.8, 4.2, 0.16), CFrame.new(wx, 8.2, pz - 9.42), COLORS.Glass, Enum.Material.Glass)
		win.Transparency = 0.35
		local glow = mpart(
			Vector3.new(4.5, 3, 0.24),
			CFrame.new(wx, 8.2, pz - 9.5),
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

	local pubDoor = mpart(
		Vector3.new(3.2, 8.4, 0.18),
		CFrame.new(px - 2.2, 4.4, pz - 10.2) * CFrame.Angles(0, math.rad(-68), 0),
		Color3.fromRGB(45, 45, 50)
	)
	pubDoor.CanCollide = false
	pubDoor.CanTouch = false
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
		local line = part(Vector3.new(620, 0.04, 0.35), CFrame.new(0, 0.5, z), yellow, Enum.Material.SmoothPlastic)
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
	local along = 26
	local side = 18
	local function nearDepot(x: number, z: number): boolean
		return math.abs(x - 44) < 32 and z < -278 and z > -348
	end
	local function addSignal(x: number, z: number, face: Vector3, phase: number)
		if nearDepot(x, z) then
			return
		end
		local model = newModel("TrafficLight")
		local base = CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(x, 0, z) + face)
		local post = part(Vector3.new(0.55, 11, 0.55), base * CFrame.new(0, 5.5, 0), COLORS.Pole, Enum.Material.Metal)
		post.Parent = model
		local head = part(Vector3.new(1.6, 4.2, 1.1), base * CFrame.new(0, 10.2, 0), COLORS.Dark, Enum.Material.Metal)
		head.Name = "SignalHead"
		head.Parent = model
		CollectionService:AddTag(head, "TrafficSignal")
		head:SetAttribute("Signal", "Red")

		local function bulb(offsetY: number, color: Color3): (Part, PointLight)
			local b = part(Vector3.new(1, 1, 0.45), base * CFrame.new(0, 10.2 + offsetY, -0.7), color, Enum.Material.Neon)
			b.Parent = model
			b.CanCollide = false
			local glow = Instance.new("PointLight")
			glow.Color = color
			glow.Range = 18
			glow.Brightness = 0
			glow.Parent = b
			return b, glow
		end
		local red, redLight = bulb(1.3, Color3.fromRGB(200, 60, 60))
		local yellow, yellowLight = bulb(0, Color3.fromRGB(230, 200, 70))
		local green, greenLight = bulb(-1.3, Color3.fromRGB(90, 200, 100))
		table.insert(trafficLights, {
			red = red,
			yellow = yellow,
			green = green,
			phase = phase,
			head = head,
			redLight = redLight,
			yellowLight = yellowLight,
			greenLight = greenLight,
		})
	end

	for _, vx in Config.City.VerticalRoadsX do
		for _, hz in Config.City.HorizontalRoadsZ do
			addSignal(vx - side, hz + along, Vector3.new(0, 0, 1), 0)
			addSignal(vx + side, hz - along, Vector3.new(0, 0, -1), 0)
			addSignal(vx + along, hz - side, Vector3.new(1, 0, 0), 5)
			addSignal(vx - along, hz + side, Vector3.new(-1, 0, 0), 5)
		end
	end
end

local function buildFlow()
	local function carAt(x: number, z: number, dir: number)
		local model = newModel("FlowCar")
		local yaw = if dir < 0 then 0 else math.pi
		local base = CFrame.new(x, 1.45, z) * CFrame.Angles(0, yaw, 0)
		local body = part(Vector3.new(6.2, 1.5, 12), base, CAR_COLORS[rng:NextInteger(1, #CAR_COLORS)])
		body.Parent = model
		body.CanCollide = false
		model.PrimaryPart = body
		local cabin = part(Vector3.new(5.4, 1.1, 5), base * CFrame.new(0, 1.1, -0.4), Color3.fromRGB(140, 170, 185), Enum.Material.Glass)
		cabin.Transparency = 0.35
		cabin.CanCollide = false
		cabin.Parent = model
		table.insert(flowCars, { model = model, x = x, z = z, dir = dir, speed = 18 })
	end
	carAt(134, -180, -1)
	carAt(146, 40, 1)
	carAt(-146, -60, -1)
	carAt(-134, 90, 1)
end

-- Уличные машины: цельный объём, все детали закреплены. Сиденья нет.
local function parkedCar(x: number, z: number, yawDeg: number)
	local model = newModel("Car")
	local cf = CFrame.new(x, 0.32, z) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local color = CAR_COLORS[rng:NextInteger(1, #CAR_COLORS)]
	local dark = Color3.fromRGB(28, 28, 32)
	local glass = Color3.fromRGB(150, 190, 205)

	local function solid(size: Vector3, offset: CFrame, partColor: Color3, material: Enum.Material?, clear: boolean?)
		local p = Instance.new("Part")
		p.Size = size
		p.CFrame = cf * offset
		p.Color = partColor
		p.Material = material or Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = not clear
		p.CanTouch = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		return p
	end

	local body = solid(Vector3.new(7.4, 1.7, 15.2), CFrame.new(0, 1.55, 0), color)
	local chassis = solid(Vector3.new(6.2, 0.35, 13.4), CFrame.new(0, 0.28, 0), color)
	chassis.Transparency = 1
	model.PrimaryPart = chassis
	solid(Vector3.new(7.1, 1.15, 4.8), CFrame.new(0, 2.35, -4.8), color)
	solid(Vector3.new(6.6, 2.15, 6.4), CFrame.new(0, 3.15, 0.35), color)
	solid(Vector3.new(6.3, 0.45, 5.6), CFrame.new(0, 4.35, 0.35), color)
	local cabin = solid(Vector3.new(6.1, 1.35, 4.8), CFrame.new(0, 3.35, 0.35), glass, Enum.Material.Glass, true)
	cabin.Transparency = 0.35
	solid(Vector3.new(7.5, 0.7, 0.55), CFrame.new(0, 1.15, -7.5), dark)
	solid(Vector3.new(7.5, 0.7, 0.55), CFrame.new(0, 1.15, 7.5), dark)
	solid(Vector3.new(1.6, 0.4, 0.2), CFrame.new(-2.2, 2.15, -7.55), Color3.fromRGB(255, 246, 214), Enum.Material.Neon, true)
	solid(Vector3.new(1.6, 0.4, 0.2), CFrame.new(2.2, 2.15, -7.55), Color3.fromRGB(255, 246, 214), Enum.Material.Neon, true)
	solid(Vector3.new(1.6, 0.4, 0.2), CFrame.new(-2.2, 2.05, 7.6), Color3.fromRGB(200, 50, 45), Enum.Material.Neon, true)
	solid(Vector3.new(1.6, 0.4, 0.2), CFrame.new(2.2, 2.05, 7.6), Color3.fromRGB(200, 50, 45), Enum.Material.Neon, true)
	for _, w in { { -3.55, -4.7 }, { 3.55, -4.7 }, { -3.55, 4.7 }, { 3.55, 4.7 } } do
		local wheel = solid(
			Vector3.new(0.7, 2.3, 2.3),
			CFrame.new(w[1], 1.15, w[2]) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(22, 22, 24),
			nil,
			true
		)
		wheel.Shape = Enum.PartType.Cylinder
	end

	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child ~= chassis then
			child.Anchored = false
			child.CanCollide = false
			child.Massless = true
			child.CanTouch = false
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = chassis
			weld.Part1 = child
			weld.Parent = child
		end
	end
	chassis.Anchored = false
	chassis.CanCollide = true
	chassis.CanTouch = true
	chassis.CustomPhysicalProperties = PhysicalProperties.new(3, 0.85, 0.02, 1, 1)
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
	Lighting.ClockTime = 17.2
	Lighting.Brightness = 2.4
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.16
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	Lighting.Ambient = Color3.fromRGB(42, 44, 52)
	Lighting.OutdoorAmbient = Color3.fromRGB(78, 82, 90)
	Lighting.EnvironmentDiffuseScale = 0.45
	Lighting.EnvironmentSpecularScale = 1
	Lighting.GeographicLatitude = 28

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.45
	bloom.Size = 28
	bloom.Threshold = 0.95
	bloom.Parent = Lighting

	local colorCorrection = Instance.new("ColorCorrectionEffect")
	colorCorrection.Saturation = 0.12
	colorCorrection.Contrast = 0.14
	colorCorrection.TintColor = Color3.fromRGB(255, 244, 230)
	colorCorrection.Parent = Lighting

	local sunRays = Instance.new("SunRaysEffect")
	sunRays.Intensity = 0.18
	sunRays.Spread = 0.7
	sunRays.Parent = Lighting

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.32
	atmosphere.Offset = 0.8
	atmosphere.Color = Color3.fromRGB(214, 186, 160)
	atmosphere.Decay = Color3.fromRGB(92, 110, 140)
	atmosphere.Glare = 0.2
	atmosphere.Haze = 1.4
	atmosphere.Parent = Lighting
end

-- === АНИМАЦИИ ГОРОДА ===

local TRAFFIC_CYCLE = 10

local function startCityAnimations()
	RunService.Heartbeat:Connect(function(dt)
		local t = os.clock()

		for _, tl in trafficLights do
			local c = (t + tl.phase) % TRAFFIC_CYCLE
			local isGreen = c < 5
			local isYellow = c >= 5 and c < 6.2
			local isRed = c >= 6.2
			tl.green.Color = isGreen and Color3.fromRGB(90, 220, 110) or Color3.fromRGB(30, 60, 35)
			tl.yellow.Color = isYellow and Color3.fromRGB(250, 220, 90) or Color3.fromRGB(70, 62, 30)
			tl.red.Color = isRed and Color3.fromRGB(240, 70, 70) or Color3.fromRGB(70, 30, 30)
			tl.greenLight.Brightness = if isGreen then 2.4 else 0
			tl.yellowLight.Brightness = if isYellow then 2.2 else 0
			tl.redLight.Brightness = if isRed then 2.6 else 0
			tl.head:SetAttribute("Signal", if isGreen then "Green" elseif isYellow then "Yellow" else "Red")
		end

		for _, car in flowCars do
			local look = Vector3.new(0, 0, car.dir)
			local hold = false
			for _, signal in CollectionService:GetTagged("TrafficSignal") do
				if signal:IsA("BasePart") and signal:GetAttribute("Signal") == "Red" then
					local rel = Vector3.new(signal.Position.X - car.x, 0, signal.Position.Z - car.z)
					local dist = rel.Magnitude
					if dist < 22 and dist > 6 and rel.Unit:Dot(look) > 0.65 then
						local face = signal.CFrame.LookVector
						local faceFlat = Vector3.new(face.X, 0, face.Z)
						if faceFlat.Magnitude > 0.1 and faceFlat.Unit:Dot(-look) > 0.5 then
							hold = true
							break
						end
					end
				end
			end
			if not hold then
				car.z += car.dir * car.speed * dt
				if car.z > 160 then
					car.z = -250
				elseif car.z < -250 then
					car.z = 160
				end
			end
			local yaw = if car.dir < 0 then 0 else math.pi
			car.model:PivotTo(CFrame.new(car.x, 1.45, car.z) * CFrame.Angles(0, yaw, 0))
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

local function offRoad(x: number, z: number): boolean
	local pad = Config.City.RoadWidth / 2 + 3
	for _, rx in Config.City.VerticalRoadsX do
		if math.abs(x - rx) < pad then
			return false
		end
	end
	for _, rz in Config.City.HorizontalRoadsZ do
		if math.abs(z - rz) < pad then
			return false
		end
	end
	return true
end

local function buildDressing()
	local C = Config.City
	local half = C.MapSize / 2
	local edge = C.RoadWidth / 2
	local curbColor = Color3.fromRGB(168, 164, 156)

	for _, x in C.VerticalRoadsX do
		local segs = freeSegments(C.HorizontalRoadsZ, -half + 8, C.River.Near - 10, C.IntersectionClear or 22)
		for _, side in { -1, 1 } do
			for _, s in segs do
				if s[2] - s[1] > 12 then
					local curb = box(x + side * (edge + 0.7), 0.62, (s[1] + s[2]) / 2, 0.55, 0.36, s[2] - s[1] - 4, curbColor, Enum.Material.Concrete)
					curb.CastShadow = true
				end
			end
		end
	end
	for _, z in C.HorizontalRoadsZ do
		local segs = freeSegments(C.VerticalRoadsX, -half + 8, half - 8, C.IntersectionClear or 22)
		for _, side in { -1, 1 } do
			for _, s in segs do
				if s[2] - s[1] > 12 then
					local curb = box((s[1] + s[2]) / 2, 0.62, z + side * (edge + 0.7), s[2] - s[1] - 4, 0.36, 0.55, curbColor, Enum.Material.Concrete)
					curb.CastShadow = true
				end
			end
		end
	end

	local function loosen(root: BasePart, extras: { BasePart })
		root.Anchored = false
		root.CanCollide = true
		root.CanTouch = true
		root.CustomPhysicalProperties = PhysicalProperties.new(1.4, 0.55, 0.2, 1, 1)
		for _, extra in extras do
			extra.Anchored = false
			extra.CanCollide = false
			extra.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = extra
			weld.Parent = extra
		end
	end
	local function bin(x: number, z: number)
		local body = pole(x, 1.35, z, 2.1, 1.25, Color3.fromRGB(40, 78, 52), Enum.Material.Metal)
		local lid = box(x, 2.55, z, 1.45, 0.18, 1.45, Color3.fromRGB(28, 32, 30), Enum.Material.Metal)
		loosen(body, { lid })
	end
	local function bollard(x: number, z: number)
		local post = pole(x, 0.95, z, 1.4, 0.35, Color3.fromRGB(40, 40, 44), Enum.Material.Metal)
		loosen(post, {})
	end
	local function board(x: number, z: number, text: string)
		pole(x, 1.1, z, 2.2, 0.25, COLORS.Pole, Enum.Material.Metal)
		local sign = box(x, 2.3, z, 1.6, 1.1, 0.15, Color3.fromRGB(245, 240, 230))
		sign.CastShadow = true
		surfaceText(sign, text, Enum.NormalId.Front, Color3.fromRGB(30, 30, 34))
		surfaceText(sign, text, Enum.NormalId.Back, Color3.fromRGB(30, 30, 34))
	end

	for z = -250, 160, 28 do
		for _, x in { -22, 22 } do
			if offRoad(x, z) then
				if math.abs(z) % 56 < 20 then
					bench(x, z, if x > 0 then 90 else -90)
				else
					bin(x, z)
				end
				bollard(x + (if x > 0 then 2 else -2), z + 6)
			end
		end
	end
	for z = -240, 120, 48 do
		if offRoad(22, z) then
			streetlight(22, z)
		end
		if offRoad(-22, z) then
			streetlight(-22, z)
		end
	end
	board(34, -156, "BOOKS")
	board(58, -156, "TEA")
	board(82, -156, "PIES")
	bin(36, -156)
	bin(100, -156)
	bench(70, -164, 180)
end

local function buildDistrictLife()
	-- Чайная между дорогами, дверь на юг, проём выше персонажа
	local tx, tz = 200, -188
	local tw, td, th, tt = 16, 12, 10, 0.7
	local tea = Color3.fromRGB(86, 54, 48)
	box(tx, 0.25, tz, tw - 1.4, 0.3, td - 1.4, Color3.fromRGB(168, 140, 110), Enum.Material.WoodPlanks)
	box(tx, th / 2, tz + td / 2 - tt / 2, tw, th, tt, tea, Enum.Material.Brick)
	box(tx - tw / 2 + tt / 2, th / 2, tz, tt, th, td, tea, Enum.Material.Brick)
	box(tx + tw / 2 - tt / 2, th / 2, tz, tt, th, td, tea, Enum.Material.Brick)
	local frontZ = tz - td / 2 + tt / 2
	local doorW = 5
	local sideW = (tw - doorW) / 2
	box(tx - doorW / 2 - sideW / 2, th / 2, frontZ, sideW, th, tt, tea, Enum.Material.Brick)
	box(tx + doorW / 2 + sideW / 2, th / 2, frontZ, sideW, th, tt, tea, Enum.Material.Brick)
	box(tx, 9.25, frontZ, doorW, 1.5, tt, tea, Enum.Material.Brick)
	local leaf = part(Vector3.new(2.2, 7.2, 0.16), CFrame.new(tx - 1.6, 3.8, frontZ - 0.8) * CFrame.Angles(0, math.rad(-60), 0), Color3.fromRGB(48, 36, 32))
	leaf.CanCollide = false
	leaf.CanTouch = false
	local sign = box(tx, 9.35, frontZ - 0.35, 6, 1.1, 0.18, Color3.fromRGB(245, 236, 214))
	surfaceText(sign, "LOCK & KETTLE", Enum.NormalId.Front, Color3.fromRGB(70, 32, 28))
	box(tx, 1.6, tz + 2, 8, 2.8, 1.4, Color3.fromRGB(62, 44, 36), Enum.Material.Wood)
	local pendant = box(tx, 8.4, tz, 1.2, 0.3, 1.2, Color3.fromRGB(255, 214, 160), Enum.Material.Neon)
	local glow = Instance.new("PointLight")
	glow.Range = 18
	glow.Brightness = 1.3
	glow.Color = Color3.fromRGB(255, 206, 150)
	glow.Parent = pendant
	for _, sx in { -3, 3 } do
		box(tx + sx, 1.5, tz - 1, 2.2, 0.2, 2.2, Color3.fromRGB(92, 64, 48), Enum.Material.Wood)
	end

	local function phoneBox(x: number, z: number)
		local body = box(x, 3.2, z, 2.4, 6.2, 2.4, Color3.fromRGB(168, 32, 36), Enum.Material.Glass)
		body.Transparency = 0.35
		box(x, 6.5, z, 2.7, 0.35, 2.7, Color3.fromRGB(120, 20, 24), Enum.Material.Metal)
		local lamp = box(x, 5.4, z, 0.6, 0.3, 0.6, Color3.fromRGB(255, 220, 160), Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Range = 10
		light.Brightness = 0.8
		light.Color = Color3.fromRGB(255, 210, 160)
		light.Parent = lamp
	end

	phoneBox(22, -70)
	phoneBox(-22, 80)
	phoneBox(158, -50)

	local function newsRack(x: number, z: number)
		box(x, 1.3, z, 2.2, 2.2, 0.8, Color3.fromRGB(32, 36, 44), Enum.Material.Metal)
		local face = box(x, 2.1, z - 0.45, 1.8, 1.1, 0.08, Color3.fromRGB(245, 240, 230))
		surfaceText(face, "GAZETTE", Enum.NormalId.Front, Color3.fromRGB(30, 30, 34))
	end

	newsRack(-22, -90)
	newsRack(22, 110)
	newsRack(168, 40)

	bench(158, -80, 90)
	bench(-158, -60, 270)
	bench(210, 36, 0)

	for _, plot in { { -320, -112 }, { -210, -78 }, { -70, -44 }, { -320, 32 }, { -210, 66 }, { -70, 100 } } do
		local hx, hz = plot[1], plot[2]
		local pane = box(hx + 1.6, 5.2, hz - 5.45, 1.6, 1.8, 0.08, Color3.fromRGB(255, 214, 160), Enum.Material.Neon)
		pane.Transparency = 0.35
		pane.CanCollide = false
		pane.CastShadow = false
		local warm = Instance.new("PointLight")
		warm.Range = 12
		warm.Brightness = 0.7
		warm.Color = Color3.fromRGB(255, 196, 140)
		warm.Parent = pane
	end

	for _, spot in { { 24, -120 }, { -24, -40 }, { 24, 70 }, { -24, 130 }, { 200, -168 }, { -200, 20 } } do
		box(spot[1], 0.7, spot[2], 2.4, 1.1, 2.4, Color3.fromRGB(70, 78, 64), Enum.Material.Concrete)
		ball(spot[1], 1.8, spot[2], 1.8, Color3.fromRGB(70, 130, 62), Enum.Material.Grass)
	end
end

local function buildSpawn()
	for _, inst in workspace:GetDescendants() do
		if inst:IsA("SpawnLocation") then
			if inst.Position.Y < 0 then
				inst:Destroy()
			else
				inst.Enabled = false
			end
		end
	end
	local spawnPos = Config.City.Spawn
	local pad = Instance.new("SpawnLocation")
	pad.Name = "DepotSpawn"
	pad.Size = Vector3.new(8, 0.4, 8)
	pad.CFrame = CFrame.new(spawnPos.X, 0.55, spawnPos.Z)
	pad.Anchored = true
	pad.Neutral = true
	pad.Duration = 0
	pad.Color = Color3.fromRGB(250, 200, 40)
	pad.Material = Enum.Material.Neon
	pad.TopSurface = Enum.SurfaceType.Smooth
	pad.BottomSurface = Enum.SurfaceType.Smooth
	pad.Parent = cityModel

	local function flatFromDoor(pos: Vector3): number
		local dx = pos.X - spawnPos.X
		local dz = pos.Z - spawnPos.Z
		return math.sqrt(dx * dx + dz * dz)
	end

	local function place(player: Player, character: Model?)
		player.RespawnLocation = pad
		character = character or player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and root:IsA("BasePart") and humanoid and not humanoid.SeatPart and flatFromDoor(root.Position) > 8 then
			character:PivotTo(CFrame.lookAt(Vector3.new(spawnPos.X, 4, spawnPos.Z), Vector3.new(44, 4, -320)))
		end
	end

	Players.PlayerAdded:Connect(function(player)
		place(player, player.Character)
		player.CharacterAdded:Connect(function(character)
			task.defer(function()
				place(player, character)
			end)
			task.delay(1.2, function()
				place(player, character)
			end)
		end)
	end)
	for _, player in Players:GetPlayers() do
		place(player)
	end
end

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
		{ "flow", buildFlow },
		{ "cars", buildParkedCars },
		{ "dressing", buildDressing },
		{ "life", buildDistrictLife },
		{ "spawn", buildSpawn },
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
