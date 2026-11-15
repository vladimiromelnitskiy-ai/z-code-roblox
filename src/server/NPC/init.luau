-- NPC-пешеходы: блочные риги, движение по маршрутам чистым скриптом (без физики),
-- плюс декоративные двухэтажные автобусы. Физика и реакции — позже.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local rng = Random.new(7)

local NPC = {}

local npcFolder

local SKIN = {
	Color3.fromRGB(255, 220, 185),
	Color3.fromRGB(240, 195, 160),
	Color3.fromRGB(215, 165, 130),
	Color3.fromRGB(165, 115, 85),
}
local SHIRT = {
	Color3.fromRGB(200, 60, 60),
	Color3.fromRGB(60, 110, 200),
	Color3.fromRGB(80, 160, 90),
	Color3.fromRGB(230, 180, 60),
	Color3.fromRGB(150, 90, 180),
	Color3.fromRGB(70, 70, 80),
	Color3.fromRGB(220, 130, 60),
}
local PANTS = {
	Color3.fromRGB(50, 55, 70),
	Color3.fromRGB(70, 60, 55),
	Color3.fromRGB(40, 45, 40),
	Color3.fromRGB(90, 80, 75),
}
local HAIR = {
	Color3.fromRGB(45, 35, 30),
	Color3.fromRGB(120, 85, 50),
	Color3.fromRGB(200, 170, 110),
	Color3.fromRGB(30, 30, 32),
	Color3.fromRGB(150, 60, 40),
}

-- === СБОРКА РИГА (блочный человечек, всё Anchored + без коллизий) ===

local function limb(size: Vector3, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Возвращает риг: модель + ссылки на части. originCF — точка на земле, поворот лицом по yaw.
export type Rig = {
	model: Model,
	torso: Part,
	head: Part,
	hair: Part,
	legL: Part,
	legR: Part,
	armL: Part,
	armR: Part,
}

function NPC.makeRig(originCF: CFrame): Rig
	if not npcFolder then
		npcFolder = Instance.new("Folder")
		npcFolder.Name = "NPC"
		npcFolder.Parent = workspace
	end

	local model = Instance.new("Model")
	model.Name = "NPC"

	local skin = SKIN[rng:NextInteger(1, #SKIN)]
	local shirt = SHIRT[rng:NextInteger(1, #SHIRT)]
	local pants = PANTS[rng:NextInteger(1, #PANTS)]
	local hairColor = HAIR[rng:NextInteger(1, #HAIR)]

	local rig: Rig = {
		model = model,
		torso = limb(Vector3.new(2, 2, 1), shirt, model),
		head = limb(Vector3.new(1.2, 1.2, 1.2), skin, model),
		hair = limb(Vector3.new(1.3, 0.4, 1.3), hairColor, model),
		legL = limb(Vector3.new(0.85, 2, 0.85), pants, model),
		legR = limb(Vector3.new(0.85, 2, 0.85), pants, model),
		armL = limb(Vector3.new(0.7, 1.9, 0.7), shirt, model),
		armR = limb(Vector3.new(0.7, 1.9, 0.7), shirt, model),
	}

	rig.origin = originCF
	model.Parent = npcFolder
	return rig
end

-- Установка позы: base — CFrame на уровне земли с нужным yaw; swing — угол качания рук/ног (рад)
local function poseRig(rig: Rig, base: CFrame, swing: number)
	local torso = base * CFrame.new(0, 3.1, 0)
	rig.torso.CFrame = torso
	rig.head.CFrame = base * CFrame.new(0, 5, 0)
	rig.hair.CFrame = base * CFrame.new(0, 5.72, 0)

	-- ноги качаются вокруг бедра (y = 2.1), руки — вокруг плеча (y = 4)
	rig.legL.CFrame = base * CFrame.new(-0.52, 2.1, 0) * CFrame.Angles(swing, 0, 0) * CFrame.new(0, -1, 0)
	rig.legR.CFrame = base * CFrame.new(0.52, 2.1, 0) * CFrame.Angles(-swing, 0, 0) * CFrame.new(0, -1, 0)
	rig.armL.CFrame = base * CFrame.new(-1.36, 4, 0) * CFrame.Angles(-swing, 0, 0) * CFrame.new(0, -0.95, 0)
	rig.armR.CFrame = base * CFrame.new(1.36, 4, 0) * CFrame.Angles(swing, 0, 0) * CFrame.new(0, -0.95, 0)
end

-- === ПЕШЕХОДЫ ===

type Walker = {
	rig: Rig,
	points: { Vector3 },
	pingPong: boolean,
	seg: number,
	bSeg: number,
	forward: boolean,
	t: number, -- пройдено по сегменту
	speed: number,
	phase: number,
	yaw: number,
}

local walkers: { Walker } = {}

local groundYAt: (x: number, z: number) -> number
do
	local C = Config.City
	groundYAt = function(x: number, z: number): number
		-- тротуары вдоль дорог (полоса 12..18 от оси)
		for _, vx in C.VerticalRoadsX do
			if math.abs(x - vx) > 12 and math.abs(x - vx) < 18 then
				return 0.4
			end
		end
		for _, hz in C.HorizontalRoadsZ do
			if math.abs(z - hz) > 12 and math.abs(z - hz) < 18 then
				return 0.4
			end
		end
		return 0.02
	end
end

-- Сегмент: из точки w.seg в точку w.bSeg
local function segLength(w: Walker): number
	return (w.points[w.bSeg] - w.points[w.seg]).Magnitude
end

local function advance(w: Walker)
	if w.pingPong then
		if w.forward then
			if w.bSeg >= #w.points then
				w.forward = false
				w.seg, w.bSeg = w.bSeg, w.bSeg - 1
			else
				w.seg, w.bSeg = w.bSeg, w.bSeg + 1
			end
		else
			if w.bSeg <= 1 then
				w.forward = true
				w.seg, w.bSeg = w.bSeg, w.bSeg + 1
			else
				w.seg, w.bSeg = w.bSeg, w.bSeg - 1
			end
		end
	else
		w.seg = w.bSeg
		w.bSeg = (w.bSeg % #w.points) + 1
	end
end

local function updateWalker(w: Walker, dt: number)
	w.t = w.t + w.speed * dt
	local len = segLength(w)
	while w.t >= len do
		w.t = w.t - len
		advance(w)
		len = segLength(w)
	end
	local a = w.points[w.seg]
	local b = w.points[w.bSeg]

	local alpha = w.t / len
	local pos = a:Lerp(b, alpha)
	local dir = (b - a).Unit
	local targetYaw = math.atan2(-dir.X, -dir.Z)
	-- плавный поворот
	local diff = math.atan2(math.sin(targetYaw - w.yaw), math.cos(targetYaw - w.yaw))
	w.yaw = w.yaw + diff * math.min(1, dt * 8)

	w.phase = w.phase + dt * w.speed * 1.7
	local swing = math.rad(26) * math.sin(w.phase)
	local bob = 0.07 * math.abs(math.sin(w.phase))
	local base = CFrame.new(pos.X, groundYAt(pos.X, pos.Z) + bob, pos.Z) * CFrame.Angles(0, w.yaw, 0)
	poseRig(w.rig, base, swing)
end

-- === ЗЕВКИ (стоящие NPC) ===

type Idler = { rig: Rig, yaw: number, phase: number }

local idlers: { Idler } = {}

local function updateIdler(i: Idler, dt: number)
	i.phase = i.phase + dt * 1.4
	local sway = math.rad(2) * math.sin(i.phase)
	local bob = 0.04 * math.sin(i.phase * 2)
	local base = i.rig.origin * CFrame.new(0, bob, 0) * CFrame.Angles(0, sway, 0)
	poseRig(i.rig, base, math.rad(3) * math.sin(i.phase * 0.8))
end

-- === АВТОБУСЫ (декор) ===

type Bus = { model: Model, axis: string, offset: number, from: number, to: number, t: number, speed: number }

local buses: { Bus } = {}

local function makeBus(): Model
	local model = Instance.new("Model")
	model.Name = "Bus"

	local function bpart(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.Parent = model
		return p
	end

	local red = Color3.fromRGB(190, 45, 45)
	bpart(Vector3.new(7, 7.6, 20), CFrame.new(0, 5.4, 0), red)
	bpart(Vector3.new(7.2, 2.2, 20.4), CFrame.new(0, 5, 0), red) -- межэтажная полоса
	for _, z in { -6, 1, 7.5 } do
		local win =
			bpart(Vector3.new(7.3, 1.6, 4.4), CFrame.new(0, 6.6, z), Color3.fromRGB(120, 150, 170), Enum.Material.Glass)
		win.Transparency = 0.4
	end
	local lower =
		bpart(Vector3.new(7.3, 1.6, 4.4), CFrame.new(0, 2.6, -1), Color3.fromRGB(120, 150, 170), Enum.Material.Glass)
	lower.Transparency = 0.4
	for _, x in { -3.4, 3.4 } do
		for _, z in { -6.5, 6.5 } do
			local cf = CFrame.new(x, 1.3, z) * CFrame.Angles(0, 0, math.rad(90))
			bpart(Vector3.new(1.4, 2.4, 2.4), cf, Color3.fromRGB(30, 30, 32))
		end
	end
	model.Parent = npcFolder
	return model
end

local function updateBus(bus: Bus, dt: number)
	local total = math.abs(bus.to - bus.from)
	bus.t = (bus.t + bus.speed * dt) % (total * 2)
	local along
	if bus.t <= total then
		along = bus.from + (bus.to - bus.from) * (bus.t / total)
	else
		along = bus.to - (bus.to - bus.from) * ((bus.t - total) / total)
	end

	local cf
	if bus.axis == "Z" then
		local dir = (bus.to > bus.from) and 1 or -1
		cf = CFrame.new(bus.offset, 4.2, along) * CFrame.Angles(0, dir > 0 and math.pi or 0, 0)
	else
		local dir = (bus.to > bus.from) and 1 or -1
		cf = CFrame.new(along, 4.2, bus.offset) * CFrame.Angles(0, dir > 0 and (math.pi / 2) or (-math.pi / 2), 0)
	end
	bus.model:PivotTo(cf)
end

-- === ЗАПУСК ===

function NPC.Start()
	if npcFolder then
		return
	end
	npcFolder = Instance.new("Folder")
	npcFolder.Name = "NPC"
	npcFolder.Parent = workspace

	-- Пешеходы по петлям
	for _, loop in Config.NPC.Loops do
		for _ = 1, Config.NPC.PerLoop do
			local seg = rng:NextInteger(1, #loop)
			local rig = NPC.makeRig(CFrame.new(loop[seg]))
			table.insert(walkers, {
				rig = rig,
				points = loop,
				pingPong = false,
				seg = seg,
				bSeg = (seg % #loop) + 1,
				forward = true,
				t = rng:NextNumber(0, 30),
				speed = rng:NextNumber(Config.NPC.WalkSpeed[1], Config.NPC.WalkSpeed[2]),
				phase = rng:NextNumber(0, math.pi * 2),
				yaw = 0,
			})
		end
	end

	-- Туда-обратно вдоль главной улицы
	for _, line in Config.NPC.PingPong do
		for _ = 1, Config.NPC.PerPingPong do
			local rig = NPC.makeRig(CFrame.new(line[1]))
			table.insert(walkers, {
				rig = rig,
				points = line,
				pingPong = true,
				seg = 1,
				bSeg = 2,
				forward = true,
				t = rng:NextNumber(0, 30),
				speed = rng:NextNumber(Config.NPC.WalkSpeed[1], Config.NPC.WalkSpeed[2]),
				phase = rng:NextNumber(0, math.pi * 2),
				yaw = 0,
			})
		end
	end

	-- Зеваки на площади
	for _, spot in Config.NPC.IdleSpots do
		local rig = NPC.makeRig(CFrame.new(spot) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
		table.insert(idlers, { rig = rig, yaw = 0, phase = rng:NextNumber(0, math.pi * 2) })
	end

	-- Автобусы
	for _, route in Config.Buses.Routes do
		local model = makeBus()
		table.insert(buses, {
			model = model,
			axis = route.Axis,
			offset = route.Offset,
			from = route.From,
			to = route.To,
			t = rng:NextNumber(0, 500),
			speed = Config.Buses.Speed,
		})
	end

	RunService.Heartbeat:Connect(function(dt)
		for _, w in walkers do
			updateWalker(w, dt)
		end
		for _, i in idlers do
			updateIdler(i, dt)
		end
		for _, b in buses do
			updateBus(b, dt)
		end
	end)
end

return NPC
