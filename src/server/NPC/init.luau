-- Живые NPC: риги с лицами, причёсками и аксессуарами (зонт, телефон, сумка),
-- поведение — ходьба с остановками и осматриванием, бегуны, сидящие на лавках,
-- разговоры парами, очередь на остановке, выгульщики собак с поводком.
-- Движение чистым скриптом (без физики), автобусы — декор.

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
	Color3.fromRGB(120, 85, 65),
}
local SHIRT = {
	Color3.fromRGB(200, 60, 60),
	Color3.fromRGB(60, 110, 200),
	Color3.fromRGB(80, 160, 90),
	Color3.fromRGB(230, 180, 60),
	Color3.fromRGB(150, 90, 180),
	Color3.fromRGB(70, 70, 80),
	Color3.fromRGB(220, 130, 60),
	Color3.fromRGB(90, 160, 170),
	Color3.fromRGB(180, 200, 220),
	Color3.fromRGB(240, 240, 235),
}
local PANTS = {
	Color3.fromRGB(50, 55, 70),
	Color3.fromRGB(70, 60, 55),
	Color3.fromRGB(40, 45, 40),
	Color3.fromRGB(90, 80, 75),
	Color3.fromRGB(35, 50, 90),
}
local HAIR = {
	Color3.fromRGB(45, 35, 30),
	Color3.fromRGB(120, 85, 50),
	Color3.fromRGB(200, 170, 110),
	Color3.fromRGB(30, 30, 32),
	Color3.fromRGB(150, 60, 40),
	Color3.fromRGB(90, 90, 95),
}
local BAGS = {
	Color3.fromRGB(160, 60, 60),
	Color3.fromRGB(60, 100, 160),
	Color3.fromRGB(210, 180, 90),
	Color3.fromRGB(80, 80, 90),
}
local DOG_COLORS = {
	Color3.fromRGB(150, 110, 70),
	Color3.fromRGB(60, 55, 50),
	Color3.fromRGB(220, 200, 160),
	Color3.fromRGB(100, 80, 60),
}

local POLE_COLOR = Color3.fromRGB(60, 60, 64)

-- === РИГ ===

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

export type Rig = {
	model: Model,
	torso: Part,
	head: Part,
	hair: Part?,
	hairStyle: number,
	legL: Part,
	legR: Part,
	armL: Part,
	armR: Part,
	origin: CFrame,
	accessory: string?,
	prop: Part?,
	prop2: Part?,
}

-- Аксессуары: "umbrella" | "phone" | "bag" | "briefcase" | nil
function NPC.makeRig(originCF: CFrame, accessory: string?): Rig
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
		hair = nil,
		hairStyle = 3,
		legL = limb(Vector3.new(0.85, 2, 0.85), pants, model),
		legR = limb(Vector3.new(0.85, 2, 0.85), pants, model),
		armL = limb(Vector3.new(0.7, 1.9, 0.7), shirt, model),
		armR = limb(Vector3.new(0.7, 1.9, 0.7), shirt, model),
		origin = originCF,
		accessory = accessory,
		prop = nil,
		prop2 = nil,
	}

	-- Лицо (классическая улыбка Roblox)
	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = rig.head

	-- Причёска: 0 — плоская, 1 — объёмная с боками, 2 — кепка, 3 — лысина
	local style = rng:NextInteger(0, 3)
	rig.hairStyle = style
	if style == 0 then
		rig.hair = limb(Vector3.new(1.3, 0.4, 1.3), hairColor, model)
	elseif style == 1 then
		rig.hair = limb(Vector3.new(1.36, 0.95, 1.26), hairColor, model)
	elseif style == 2 then
		rig.hair = limb(Vector3.new(1.34, 0.5, 1.34), Color3.fromRGB(40, 60, 110), model)
	end

	-- Аксессуары
	if accessory == "umbrella" then
		rig.prop = limb(Vector3.new(0.22, 4.6, 0.22), POLE_COLOR, model)
		rig.prop2 = limb(Vector3.new(0.3, 5, 5), Color3.fromRGB(60, 70, 120), model)
	elseif accessory == "bag" then
		rig.prop = limb(Vector3.new(1.1, 1.4, 0.6), BAGS[rng:NextInteger(1, #BAGS)], model)
	elseif accessory == "briefcase" then
		rig.prop = limb(Vector3.new(1.2, 1, 0.5), Color3.fromRGB(90, 65, 45), model)
	elseif accessory == "phone" then
		rig.prop = limb(Vector3.new(0.5, 0.9, 0.12), Color3.fromRGB(25, 25, 30), model)
	end

	model.Parent = npcFolder
	return rig
end

-- === ПОЗЫ ===

-- base: CFrame на уровне земли (или сиденья) с yaw. mode: walk | idle | sit | talk
local function poseRig(rig: Rig, base: CFrame, swing: number, mode: string)
	local sit = mode == "sit"
	local torsoY = sit and 1 or 3.1
	rig.torso.CFrame = base * CFrame.new(0, torsoY, 0)
	rig.head.CFrame = base * CFrame.new(0, torsoY + 1.9, 0)
	if rig.hair then
		local hair = rig.hair
		if rig.hairStyle == 1 then
			hair.CFrame = base * CFrame.new(0, torsoY + 2.32, -0.04)
		else
			hair.CFrame = base * CFrame.new(0, torsoY + 2.62, 0)
		end
	end

	if sit then
		rig.legL.CFrame = base * CFrame.new(-0.52, 0, 0) * CFrame.Angles(math.rad(70), 0, 0) * CFrame.new(0, -0.5, 0)
		rig.legR.CFrame = base * CFrame.new(0.52, 0, 0) * CFrame.Angles(math.rad(70), 0, 0) * CFrame.new(0, -0.5, 0)
		rig.armL.CFrame = base
			* CFrame.new(-1.36, torsoY + 0.9, 0.3)
			* CFrame.Angles(math.rad(-35), 0, 0)
			* CFrame.new(0, -0.95, 0)
		rig.armR.CFrame = base
			* CFrame.new(1.36, torsoY + 0.9, 0.3)
			* CFrame.Angles(math.rad(-35), 0, 0)
			* CFrame.new(0, -0.95, 0)
	else
		rig.legL.CFrame = base * CFrame.new(-0.52, 2.1, 0) * CFrame.Angles(swing, 0, 0) * CFrame.new(0, -1, 0)
		rig.legR.CFrame = base * CFrame.new(0.52, 2.1, 0) * CFrame.Angles(-swing, 0, 0) * CFrame.new(0, -1, 0)

		local armSwingL = -swing
		local armSwingR = swing
		if rig.accessory == "phone" then
			armSwingL = math.rad(-75)
		elseif rig.accessory == "umbrella" or rig.accessory == "bag" or rig.accessory == "briefcase" then
			armSwingR = math.rad(-12)
		elseif mode == "talk" then
			armSwingR = math.rad(20) + swing * 0.4
		end
		rig.armL.CFrame = base * CFrame.new(-1.36, 4, 0) * CFrame.Angles(armSwingL, 0, 0) * CFrame.new(0, -0.95, 0)
		rig.armR.CFrame = base * CFrame.new(1.36, 4, 0) * CFrame.Angles(armSwingR, 0, 0) * CFrame.new(0, -0.95, 0)
	end

	-- Аксессуары вслед за руками
	if rig.prop then
		local handL = rig.armL.CFrame * CFrame.new(0, -1.9, 0)
		local handR = rig.armR.CFrame * CFrame.new(0, -1.9, 0)
		if rig.accessory == "umbrella" and rig.prop2 then
			local topPos = handR.Position + Vector3.new(0, 2.3, 0)
			rig.prop.CFrame = CFrame.new(topPos)
			rig.prop2.CFrame = CFrame.new(topPos + Vector3.new(0, 1.7, 0)) * CFrame.Angles(0, 0, math.rad(90))
		elseif rig.accessory == "phone" then
			rig.prop.CFrame = handL * CFrame.Angles(math.rad(-20), 0, 0) * CFrame.new(0, -0.1, -0.35)
		else
			rig.prop.CFrame = handR * CFrame.new(0, -0.8, 0)
		end
	end
end

-- === ПОВЕДЕНИЯ ===

type Walker = {
	rig: Rig,
	points: { Vector3 },
	seg: number,
	bSeg: number,
	forward: boolean,
	t: number,
	speed: number,
	phase: number,
	yaw: number,
	jogger: boolean,
	pauseLeft: number,
	lookPhase: number,
}

local walkers: { Walker } = {}

local function segLength(w: Walker): number
	return (w.points[w.bSeg] - w.points[w.seg]).Magnitude
end

local function advance(w: Walker)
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
end

local groundYAt: (x: number, z: number) -> number
do
	local C = Config.City
	groundYAt = function(x: number, z: number): number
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

-- Возвращает позицию и yaw (нужно собакам)
local function updateWalker(w: Walker, dt: number): (Vector3, number, boolean)
	local mode = "walk"

	if w.pauseLeft > 0 then
		w.pauseLeft -= dt
		mode = "idle"
		w.lookPhase += dt * 1.1
		w.yaw += math.sin(w.lookPhase) * dt * 1.4
	else
		if rng:NextNumber() < Config.NPC.PauseChancePerSecond * dt then
			w.pauseLeft = rng:NextNumber(Config.NPC.PauseTime[1], Config.NPC.PauseTime[2])
		end
		w.t = w.t + w.speed * dt
		local len = segLength(w)
		while w.t >= len do
			w.t = w.t - len
			advance(w)
			len = segLength(w)
		end
	end

	local a = w.points[w.seg]
	local b = w.points[w.bSeg]
	local alpha = math.clamp(w.t / segLength(w), 0, 1)
	local pos = a:Lerp(b, alpha)

	if mode == "walk" then
		local dir = (b - a).Unit
		local targetYaw = math.atan2(-dir.X, -dir.Z)
		local diff = math.atan2(math.sin(targetYaw - w.yaw), math.cos(targetYaw - w.yaw))
		w.yaw = w.yaw + diff * math.min(1, dt * 8)
	end

	local swingAmp = w.jogger and math.rad(38) or math.rad(26)
	local speedPhase = w.jogger and 2.4 or 1.7
	w.phase += dt * w.speed * speedPhase
	local swing = (mode == "walk") and swingAmp * math.sin(w.phase) or math.rad(4) * math.sin(w.phase * 0.5)
	local bob = (mode == "walk") and ((w.jogger and 0.12) or 0.07) * math.abs(math.sin(w.phase))
		or 0.03 * math.sin(w.phase * 0.5)

	local base = CFrame.new(pos.X, groundYAt(pos.X, pos.Z) + bob, pos.Z) * CFrame.Angles(0, w.yaw, 0)
	poseRig(w.rig, base, swing, mode)
	return pos, w.yaw, mode == "walk"
end

-- === СОБАКИ ===

type Dog = {
	body: Part,
	head: Part,
	earL: Part,
	earR: Part,
	tail: Part,
	legs: { Part },
	leash: Part,
	phase: number,
}

local function makeDog(): Dog
	local model = Instance.new("Model")
	model.Name = "Dog"
	local color = DOG_COLORS[rng:NextInteger(1, #DOG_COLORS)]

	local dog: Dog = {
		body = limb(Vector3.new(1, 1, 2.2), color, model),
		head = limb(Vector3.new(0.9, 0.9, 0.9), color, model),
		earL = limb(Vector3.new(0.2, 0.4, 0.3), color, model),
		earR = limb(Vector3.new(0.2, 0.4, 0.3), color, model),
		tail = limb(Vector3.new(0.2, 0.2, 0.9), color, model),
		legs = {
			limb(Vector3.new(0.25, 0.8, 0.25), color, model),
			limb(Vector3.new(0.25, 0.8, 0.25), color, model),
			limb(Vector3.new(0.25, 0.8, 0.25), color, model),
			limb(Vector3.new(0.25, 0.8, 0.25), color, model),
		},
		leash = limb(Vector3.new(1, 0.15, 0.15), Color3.fromRGB(70, 55, 40), model),
		phase = rng:NextNumber(0, math.pi * 2),
	}

	local eye = Instance.new("Decal")
	eye.Texture = "rbxasset://textures/face.png"
	eye.Face = Enum.NormalId.Front
	eye.Parent = dog.head

	model.Parent = npcFolder
	return dog
end

local function updateDog(dog: Dog, ownerPos: Vector3, ownerYaw: number, moving: boolean, dt: number)
	local fwd = Vector3.new(-math.sin(ownerYaw), 0, -math.cos(ownerYaw))
	local left = Vector3.new(-fwd.Z, 0, fwd.X)
	local sway = math.sin(dog.phase) * 0.8
	local pos = ownerPos + fwd * 3.2 + left * (2.2 + sway * 0.4)
	local ground = groundYAt(pos.X, pos.Z)

	dog.phase += dt * (moving and 9 or 2)
	local yaw = ownerYaw + (moving and math.rad(8) or math.pi)

	local base = CFrame.new(pos.X, ground, pos.Z) * CFrame.Angles(0, yaw, 0)
	dog.body.CFrame = base * CFrame.new(0, 1.35, 0)
	dog.head.CFrame = base * CFrame.new(0, 1.85, -1.3)
	dog.earL.CFrame = base * CFrame.new(-0.3, 2.35, -1.25) * CFrame.Angles(0, 0, math.rad(15))
	dog.earR.CFrame = base * CFrame.new(0.3, 2.35, -1.25) * CFrame.Angles(0, 0, math.rad(-15))
	dog.tail.CFrame = base * CFrame.new(0, 1.7, 1.35) * CFrame.Angles(math.rad(35), math.sin(dog.phase * 2) * 0.6, 0)

	local stepSwing = moving and math.rad(30) or math.rad(4)
	for i, leg in dog.legs do
		local phaseShift = ((i - 1) % 2 == 0) and 1 or -1
		leg.CFrame = base
			* CFrame.new((i <= 2 and -0.35 or 0.35), 0.9, (i % 2 == 1 and -0.7 or 0.7))
			* CFrame.Angles(stepSwing * phaseShift * math.sin(dog.phase), 0, 0)
			* CFrame.new(0, -0.4, 0)
	end

	-- Поводок: рука хозяина → ошейник
	local handPos = ownerPos + Vector3.new(0, 3.3, 0) + fwd * 1
	local collar = base * Vector3.new(0, 1.5, -0.9)
	local dir = collar - handPos
	local dist = math.max(dir.Magnitude, 0.5)
	local mid = (handPos + collar) / 2
	dog.leash.Size = Vector3.new(dist, 0.15, 0.15)
	dog.leash.CFrame = CFrame.lookAt(mid, collar) * CFrame.Angles(0, math.rad(-90), 0)
end

-- === СТОЯЧИЕ: СИДЯЩИЕ, РАЗГОВОРЫ, ОЧЕРЕДЬ ===

type Stander = {
	rig: Rig,
	yaw: number,
	phase: number,
	mode: string,
}

local standers: { Stander } = {}

local function updateStander(s: Stander, dt: number)
	s.phase += dt * 1.4
	local bob = 0.04 * math.sin(s.phase * 2)

	local yaw = s.yaw
	if s.mode == "talk" then
		yaw += math.rad(4) * math.sin(s.phase)
	end

	if s.mode == "sit" then
		poseRig(s.rig, s.rig.origin * CFrame.Angles(0, yaw, 0), 0, "sit")
		return
	end

	local base = s.rig.origin * CFrame.new(0, bob, 0) * CFrame.Angles(0, yaw, 0)
	local swing = (s.mode == "talk") and math.rad(14) * math.sin(s.phase * 1.3) or math.rad(3) * math.sin(s.phase * 0.8)
	poseRig(s.rig, base, swing, s.mode)
end

-- === АВТОБУСЫ ===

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
	bpart(Vector3.new(7.2, 2.2, 20.4), CFrame.new(0, 5, 0), red)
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
			bpart(
				Vector3.new(1.4, 2.4, 2.4),
				CFrame.new(x, 1.3, z) * CFrame.Angles(0, 0, math.rad(90)),
				Color3.fromRGB(30, 30, 32)
			)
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

local function pickAccessory(): string?
	local roll = rng:NextNumber()
	if roll < Config.NPC.UmbrellaChance then
		return "umbrella"
	elseif roll < Config.NPC.UmbrellaChance + Config.NPC.PhoneChance then
		return "phone"
	elseif roll < Config.NPC.UmbrellaChance + Config.NPC.PhoneChance + Config.NPC.BagChance then
		return (rng:NextInteger(0, 1) == 0) and "bag" or "briefcase"
	end
	return nil
end

function NPC.Start()
	if npcFolder then
		return
	end
	npcFolder = Instance.new("Folder")
	npcFolder.Name = "NPC"
	npcFolder.Parent = workspace

	local dogWalkers: { { walker: Walker, dog: Dog } } = {}

	local function spawnWalker(points: { Vector3 }, pingPong: boolean, withDog: boolean)
		local seg, bSeg
		if pingPong then
			seg, bSeg = 1, 2
		else
			seg = rng:NextInteger(1, #points)
			bSeg = (seg % #points) + 1
		end
		local jogger = (not withDog) and rng:NextNumber() < Config.NPC.JoggerChance
		local speed
		if withDog then
			speed = rng:NextNumber(4.5, 5.5)
		elseif jogger then
			speed = rng:NextNumber(12, 14)
		else
			speed = rng:NextNumber(Config.NPC.WalkSpeed[1], Config.NPC.WalkSpeed[2])
		end
		local accessory = withDog and "bag" or pickAccessory()
		local walker: Walker = {
			rig = NPC.makeRig(CFrame.new(points[seg]), accessory),
			points = points,
			seg = seg,
			bSeg = bSeg,
			forward = true,
			t = rng:NextNumber(0, 20),
			speed = speed,
			phase = rng:NextNumber(0, math.pi * 2),
			yaw = 0,
			jogger = jogger,
			pauseLeft = 0,
			lookPhase = rng:NextNumber(0, math.pi * 2),
		}
		table.insert(walkers, walker)
		if withDog then
			table.insert(dogWalkers, { walker = walker, dog = makeDog() })
		end
	end

	for _, loop in Config.NPC.Loops do
		for _ = 1, Config.NPC.PerLoop do
			spawnWalker(loop, false, false)
		end
	end
	for _, line in Config.NPC.PingPong do
		for _ = 1, Config.NPC.PerPingPong do
			spawnWalker(line, true, false)
		end
	end
	for _, line in Config.NPC.DogWalkers do
		spawnWalker(line, true, true)
	end

	-- Сидящие на лавках (позиция с высотой сиденья из конфига)
	for _, s in Config.NPC.Sitters do
		local pos, yawDeg = s[1], s[2]
		local rig = NPC.makeRig(CFrame.new(pos.X, pos.Y, pos.Z), nil)
		table.insert(
			standers,
			{ rig = rig, yaw = math.rad(yawDeg), phase = rng:NextNumber(0, math.pi * 2), mode = "sit" }
		)
	end

	-- Разговоры парами: стоят лицом к лицу и жестикулируют
	for _, pair in Config.NPC.TalkPairs do
		local pa, pb = pair[1], pair[2]
		local dir = (pb - pa).Unit
		local yawA = math.atan2(-dir.X, -dir.Z)
		local yawB = yawA + math.pi
		local rigA = NPC.makeRig(CFrame.new(pa), (rng:NextNumber() < 0.5) and "bag" or nil)
		local rigB = NPC.makeRig(CFrame.new(pb), nil)
		table.insert(standers, { rig = rigA, yaw = yawA, phase = 0, mode = "talk" })
		table.insert(standers, { rig = rigB, yaw = yawB, phase = 2, mode = "talk" })
	end

	-- Очередь на остановках (смотрят на дорогу)
	for _, q in Config.NPC.BusQueue do
		local pos, yawDeg = q[1], q[2]
		local rig = NPC.makeRig(CFrame.new(pos), (rng:NextNumber() < 0.5) and "briefcase" or nil)
		table.insert(
			standers,
			{ rig = rig, yaw = math.rad(yawDeg), phase = rng:NextNumber(0, math.pi * 2), mode = "idle" }
		)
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

	-- 20 Гц вместо каждого кадра: втрое меньше нагрузки на сервер и репликацию
	local UPDATE_RATE = 1 / 20
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < UPDATE_RATE then
			return
		end
		local step = acc
		acc = 0
		for _, w in walkers do
			updateWalker(w, step)
		end
		for _, pair in dogWalkers do
			local pos, yaw, moving = updateWalker(pair.walker, step)
			updateDog(pair.dog, pos, yaw, moving, step)
		end
		for _, s in standers do
			updateStander(s, step)
		end
		for _, b in buses do
			updateBus(b, step)
		end
	end)
end

return NPC
