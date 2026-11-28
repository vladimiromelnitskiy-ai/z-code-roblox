-- Живые NPC на настоящих R15-ригах (как персонажи игроков): HumanoidDescription
-- с цветами кожи/одежды, улыбка, разброс роста, анимации бега/простоя,
-- ходьба через Humanoid:MoveTo. Собаки с поводком и автобусы — скриптовые.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local rng = Random.new(7)

local NPC = {}

local npcFolder

local r6walkAnims: { { humanoid: Humanoid, shoulders: { Motor6D? }, hips: { Motor6D? }, phase: number } } = {}

local SKIN = {
	Color3.fromRGB(255, 220, 185),
	Color3.fromRGB(240, 195, 160),
	Color3.fromRGB(215, 165, 130),
	Color3.fromRGB(165, 115, 85),
	Color3.fromRGB(120, 85, 65),
	Color3.fromRGB(90, 62, 48),
}
local SHIRT = {
	Color3.fromRGB(24, 24, 28),
	Color3.fromRGB(236, 232, 224),
	Color3.fromRGB(88, 102, 72),
	Color3.fromRGB(196, 168, 132),
	Color3.fromRGB(36, 52, 92),
	Color3.fromRGB(150, 62, 48),
	Color3.fromRGB(70, 78, 88),
	Color3.fromRGB(214, 206, 190),
	Color3.fromRGB(92, 48, 64),
	Color3.fromRGB(48, 48, 52),
}
local PANTS = {
	Color3.fromRGB(28, 28, 32),
	Color3.fromRGB(42, 52, 78),
	Color3.fromRGB(70, 74, 58),
	Color3.fromRGB(92, 90, 86),
	Color3.fromRGB(168, 148, 120),
}
local SNEAKERS = {
	Color3.fromRGB(236, 236, 232),
	Color3.fromRGB(24, 24, 26),
	Color3.fromRGB(120, 122, 128),
	Color3.fromRGB(176, 48, 42),
}
local HAIR = {
	Color3.fromRGB(45, 35, 30),
	Color3.fromRGB(120, 85, 50),
	Color3.fromRGB(200, 170, 110),
	Color3.fromRGB(30, 30, 32),
	Color3.fromRGB(150, 60, 40),
	Color3.fromRGB(90, 90, 95),
}

local DOG_COLORS = {
	Color3.fromRGB(150, 110, 70),
	Color3.fromRGB(60, 55, 50),
	Color3.fromRGB(220, 200, 160),
	Color3.fromRGB(100, 80, 60),
}

-- Анимации своего типа рига. Чужой клип ломает ноги.
local ANIM_R6_IDLE = "rbxassetid://180435571"
local ANIM_R15_WALK = "rbxassetid://507777826"
local ANIM_R15_IDLE = "rbxassetid://507766388"

-- === СОЗДАНИЕ ПЕРСОНАЖА ===

-- Запасной классический риг R6: собирается из простых деталей, не зависит от API аватаров
local function buildR6(skin: Color3, shirt: Color3, pants: Color3): Model
	local model = Instance.new("Model")

	local function part(name: string, size: Vector3, color: Color3): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		return p
	end

	local hrp = part("HumanoidRootPart", Vector3.new(2, 2, 1), shirt)
	hrp.Transparency = 1
	local torso = part("Torso", Vector3.new(2, 2, 1), shirt)
	local head = part("Head", Vector3.new(1.2, 1.2, 1.2), skin)
	local la = part("Left Arm", Vector3.new(1, 2, 1), shirt)
	local ra = part("Right Arm", Vector3.new(1, 2, 1), shirt)
	local ll = part("Left Leg", Vector3.new(1, 2, 1), pants)
	local rl = part("Right Leg", Vector3.new(1, 2, 1), pants)

	local function motor(name: string, parent: BasePart, child: BasePart, c0: CFrame, c1: CFrame)
		local m = Instance.new("Motor6D")
		m.Name = name
		m.Part0 = parent
		m.Part1 = child
		m.C0 = c0
		m.C1 = c1
		m.Parent = parent
		return m
	end

	-- Стандартные смещения суставов R6
	torso.CFrame = CFrame.new(0, 3, 0)
	hrp.CFrame = torso.CFrame
	head.CFrame = torso.CFrame * CFrame.new(0, 1.5, 0)
	la.CFrame = torso.CFrame * CFrame.new(-1.5, 0, 0)
	ra.CFrame = torso.CFrame * CFrame.new(1.5, 0, 0)
	ll.CFrame = torso.CFrame * CFrame.new(-0.5, -2, 0)
	rl.CFrame = torso.CFrame * CFrame.new(0.5, -2, 0)

	-- Классические суставы R6: без поворота бёдер ноги торчат в стороны
	local rootJointCF = CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
	local hipL = CFrame.Angles(0, math.rad(-90), 0)
	local hipR = CFrame.Angles(0, math.rad(90), 0)
	motor("RootJoint", hrp, torso, rootJointCF, rootJointCF)
	motor("Neck", torso, head, CFrame.new(0, 1, 0) * rootJointCF, CFrame.new(0, -0.5, 0) * rootJointCF)
	motor("Left Shoulder", torso, la, CFrame.new(-1, 0.5, 0) * hipL, CFrame.new(0.5, 0.5, 0) * hipL)
	motor("Right Shoulder", torso, ra, CFrame.new(1, 0.5, 0) * hipR, CFrame.new(-0.5, 0.5, 0) * hipR)
	motor("Left Hip", torso, ll, CFrame.new(-1, -1, 0) * hipL, CFrame.new(-0.5, 1, 0) * hipL)
	motor("Right Hip", torso, rl, CFrame.new(1, -1, 0) * hipR, CFrame.new(0.5, 1, 0) * hipR)

	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head

	local humanoid = Instance.new("Humanoid")
	humanoid.Parent = model
	model.PrimaryPart = hrp
	model.Name = "NPC"
	return model
end

NPC.LastError = nil

-- Возвращает модель персонажа с гуманоидом, цветами и лицом
function NPC.makeHuman(
	pos: Vector3,
	yaw: number,
	walkSpeed: number?,
	skinColor: Color3?,
	shirtColor: Color3?,
	pantsColor: Color3?
): (Model, Humanoid)
	if not npcFolder then
		npcFolder = Instance.new("Folder")
		npcFolder.Name = "NPC"
		npcFolder.Parent = workspace
	end
	local skin = skinColor or SKIN[rng:NextInteger(1, #SKIN)]
	local shirt = shirtColor or SHIRT[rng:NextInteger(1, #SHIRT)]
	local pants = pantsColor or PANTS[rng:NextInteger(1, #PANTS)]

	-- R15 под защитой; при сбое — процедурный R6 (собирается всегда)
	local rig: Model? = nil
	local r15ok, r15result = pcall(function()
		return Players:CreateHumanoidRigFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end)
	if r15ok and r15result then
		rig = r15result
	else
		NPC.LastError = tostring(r15result)
		warn("[NPC] R15 create failed, using R6 fallback: " .. tostring(r15result))
		rig = buildR6(skin, shirt, pants)
	end
	local isR6 = not r15ok
	if not rig then
		rig = buildR6(skin, shirt, pants)
	end

	local partColors: { [string]: Color3 } = {
		["Left Arm"] = shirt,
		["Right Arm"] = shirt,
		["Left Leg"] = pants,
		["Right Leg"] = pants,
		["Torso"] = shirt,
		Head = skin,
		UpperTorso = shirt,
		LowerTorso = shirt,
		LeftUpperArm = shirt,
		LeftLowerArm = skin,
		LeftHand = skin,
		RightUpperArm = shirt,
		RightLowerArm = skin,
		RightHand = skin,
		LeftUpperLeg = pants,
		LeftLowerLeg = pants,
		LeftFoot = SNEAKERS[rng:NextInteger(1, #SNEAKERS)],
		RightUpperLeg = pants,
		RightLowerLeg = pants,
		RightFoot = SNEAKERS[rng:NextInteger(1, #SNEAKERS)],
	}
	for _, part in rig:GetDescendants() do
		if part:IsA("BasePart") and partColors[part.Name] then
			part.Color = partColors[part.Name]
		end
	end

	-- Лицо-улыбка и причёска на голову
	local head = rig:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local face = Instance.new("Decal")
		face.Texture = "rbxasset://textures/face.png"
		face.Face = Enum.NormalId.Front
		face.Parent = head

		local hairRoll = rng:NextNumber()
		if hairRoll < 0.55 then
			-- купол причёски
			local hair = Instance.new("Part")
			hair.Shape = Enum.PartType.Ball
			hair.Size = Vector3.new(1.45, 0.75, 1.45)
			hair.Color = HAIR[rng:NextInteger(1, #HAIR)]
			hair.Material = Enum.Material.Fabric
			hair.CanCollide = false
			hair.CanQuery = false
			hair.Massless = true
			hair.Name = "Hair"
			hair.CFrame = head.CFrame * CFrame.new(0, 0.45, -0.06)
			hair.Parent = rig
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = head
			weld.Part1 = hair
			weld.Parent = hair
			-- чёлка
			local fringe = hair:Clone()
			fringe.Size = Vector3.new(1.45, 0.3, 0.5)
			fringe.CFrame = head.CFrame * CFrame.new(0, 0.25, -0.52)
			fringe.Parent = rig
			local fw = Instance.new("WeldConstraint")
			fw.Part0 = head
			fw.Part1 = fringe
			fw.Parent = fringe
		elseif hairRoll < 0.7 then
			-- кепка
			local cap = Instance.new("Part")
			cap.Size = Vector3.new(1.4, 0.4, 1.4)
			cap.Color = SHIRT[rng:NextInteger(1, #SHIRT)]
			cap.Material = Enum.Material.Fabric
			cap.CanCollide = false
			cap.CanQuery = false
			cap.Massless = true
			cap.Name = "Hair"
			cap.CFrame = head.CFrame * CFrame.new(0, 0.42, 0)
			cap.Parent = rig
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = head
			weld.Part1 = cap
			weld.Parent = cap
			local peak = cap:Clone()
			peak.Size = Vector3.new(1.3, 0.18, 0.7)
			peak.CFrame = head.CFrame * CFrame.new(0, 0.28, -0.95)
			peak.Parent = rig
			local sw = Instance.new("WeldConstraint")
			sw.Part0 = head
			sw.Part1 = peak
			sw.Parent = peak
		end
	end

	local humanoid = rig:FindFirstChildOfClass("Humanoid")
	humanoid.WalkSpeed = walkSpeed or rng:NextNumber(Config.NPC.WalkSpeed[1], Config.NPC.WalkSpeed[2])
	if rig:FindFirstChild("UpperTorso") then
		if humanoid.HipHeight < 1.5 then
			humanoid.HipHeight = 2
		end
	else
		humanoid.HipHeight = 0
		humanoid.AutomaticScalingEnabled = false
	end
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.BreakJointsOnDeath = false
	humanoid.MaxHealth = 100

	rig:PivotTo(CFrame.new(pos.X, pos.Y + 3, pos.Z) * CFrame.Angles(0, yaw, 0))
	rig.Parent = npcFolder

	-- Для R6: процедурная походка (махи руками и ногами через моторы)
	if isR6 then
		local function motorOf(name: string): Motor6D?
			local m = rig:FindFirstChild(name, true)
			return (m and m:IsA("Motor6D") and m) or nil
		end
		local shoulders = { motorOf("Left Shoulder"), motorOf("Right Shoulder") }
		local hips = { motorOf("Left Hip"), motorOf("Right Hip") }
		for _, m in shoulders do
			if m then
				m.MaxVelocity = 0.35
			end
		end
		for _, m in hips do
			if m then
				m.MaxVelocity = 0.35
			end
		end
		table.insert(r6walkAnims, {
			humanoid = humanoid,
			shoulders = shoulders,
			hips = hips,
			phase = rng:NextNumber(0, math.pi * 2),
		})
	end
	return rig, humanoid
end

local function loadTrack(humanoid: Humanoid, id: string): AnimationTrack?
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	local ok, track = pcall(function()
		local anim = Instance.new("Animation")
		anim.AnimationId = id
		return animator:LoadAnimation(anim)
	end)
	return ok and track or nil
end

-- Стоячая поза с лёгким дыханием (иначе риг замирает как манекен)
function NPC.bindChat(rig: Model)
	local host = rig:FindFirstChild("HumanoidRootPart") or rig:FindFirstChild("Head")
	if not host or not host:IsA("BasePart") then
		return
	end
	if host:FindFirstChild("ChatPrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ChatPrompt"
	prompt.ActionText = "Поговорить"
	prompt.ObjectText = "Прохожий"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = host
	prompt.Triggered:Connect(function(player)
		local lines = Config.NPC.Chat
		local pick = lines[rng:NextInteger(1, #lines)]
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local talk = remotes and remotes:FindFirstChild("Talk")
		if talk and talk:IsA("RemoteEvent") then
			talk:FireClient(player, pick.Line, pick.Replies[1], pick.Replies[2])
		end
	end)
end

function NPC.playIdle(humanoid: Humanoid)
	local rig = humanoid.Parent
	local id = if rig and rig:FindFirstChild("UpperTorso") then ANIM_R15_IDLE else ANIM_R6_IDLE
	local track = loadTrack(humanoid, id)
	if track then
		track.Priority = Enum.AnimationPriority.Idle
		track.Looped = true
		track:Play(0.3)
	end
end

local playIdle = NPC.playIdle

-- Предмет в руке (сумка, портфель, зонт)
local function attachProp(rig: Model, propName: string)
	local hand = rig:FindFirstChild("RightHand") or rig:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") then
		return
	end

	local prop: Part
	if propName == "umbrella" then
		prop = Instance.new("Part")
		prop.Size = Vector3.new(0.2, 4.4, 0.2)
		prop.Color = Color3.fromRGB(60, 60, 64)
		prop.Material = Enum.Material.Metal
		prop.CFrame = hand.CFrame * CFrame.new(0, 2.6, 0)
	elseif propName == "briefcase" then
		prop = Instance.new("Part")
		prop.Size = Vector3.new(1.2, 1, 0.5)
		prop.Color = Color3.fromRGB(90, 65, 45)
		prop.Material = Enum.Material.Leather
		prop.CFrame = hand.CFrame * CFrame.new(0, -0.8, 0)
	else
		prop = Instance.new("Part")
		prop.Size = Vector3.new(1.1, 1.4, 0.6)
		prop.Color = SHIRT[rng:NextInteger(1, #SHIRT)]
		prop.Material = Enum.Material.Fabric
		prop.CFrame = hand.CFrame * CFrame.new(0, -0.8, 0)
	end
	prop.CanCollide = false
	prop.Massless = true
	prop.Name = "Prop"
	prop.Parent = rig

	if propName == "umbrella" then
		local canopy = Instance.new("Part")
		canopy.Size = Vector3.new(0.3, 4.6, 4.6)
		canopy.Color = Color3.fromRGB(60, 70, 120)
		canopy.Material = Enum.Material.Fabric
		canopy.CanCollide = false
		canopy.Massless = true
		canopy.Name = "Prop"
		canopy.CFrame = prop.CFrame * CFrame.new(0, 2.1, 0) * CFrame.Angles(0, 0, math.rad(90))
		canopy.Parent = rig
		local cw = Instance.new("WeldConstraint")
		cw.Part0 = prop
		cw.Part1 = canopy
		cw.Parent = canopy
	end

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hand
	weld.Part1 = prop
	weld.Parent = prop
end

local function pickProp(): string?
	local roll = rng:NextNumber()
	if roll < Config.NPC.UmbrellaChance then
		return "umbrella"
	elseif roll < Config.NPC.UmbrellaChance + Config.NPC.BagChance then
		return (rng:NextInteger(0, 1) == 0) and "bag" or "briefcase"
	end
	return nil
end

-- === ХОДЬБА (MoveTo по маршруту с анимацией бега) ===

local walkerRoots: { { model: Model, humanoid: Humanoid, speed: number, yielding: boolean } } = {}

local function startWalker(rig: Model, humanoid: Humanoid, points: { Vector3 }, pingPong: boolean)
	local r15 = rig:FindFirstChild("UpperTorso") ~= nil
	local moveTrack = if r15 then loadTrack(humanoid, ANIM_R15_WALK) else nil
	local idleTrack = if r15 then loadTrack(humanoid, ANIM_R15_IDLE) else nil
	if moveTrack then
		moveTrack.Priority = Enum.AnimationPriority.Movement
		moveTrack.Looped = true
	end
	if idleTrack then
		idleTrack.Priority = Enum.AnimationPriority.Idle
		idleTrack.Looped = true
	end
	local seg, forward = 1, true
	table.insert(walkerRoots, { model = rig, humanoid = humanoid, speed = humanoid.WalkSpeed, yielding = false })

	task.spawn(function()
		while rig.Parent do
			local target = points[seg]
			humanoid:MoveTo(target)
			if moveTrack then
				moveTrack:Play(0.2)
			end
			humanoid.MoveToFinished:Wait()
			if moveTrack then
				moveTrack:Stop(0.2)
			end

			-- пауза осмотреться: живая idle-поза, а не замирание
			if idleTrack then
				idleTrack:Play(0.3)
			end
			if rng:NextNumber() < 0.35 then
				task.wait(rng:NextNumber(1, 3))
			else
				task.wait(0.1)
			end
			if idleTrack then
				idleTrack:Stop(0.3)
			end

			if pingPong then
				if forward then
					seg += 1
					if seg >= #points then
						seg = #points - 1
						forward = false
					end
				else
					seg -= 1
					if seg <= 1 then
						seg = 2
						forward = true
					end
				end
			else
				seg = (seg % #points) + 1
			end
		end
	end)
end

-- === СОБАКИ ===

type Dog = {
	body: Part,
	head: Part,
	tail: Part,
	legs: { Part },
	leash: Part,
	phase: number,
	owner: Model,
}

local dogs: { Dog } = {}

local function dlimb(size: Vector3, color: Color3, model: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = model
	return p
end

local function makeDog(owner: Model): Dog
	local model = Instance.new("Model")
	model.Name = "Dog"
	local color = DOG_COLORS[rng:NextInteger(1, #DOG_COLORS)]

	local dog: Dog = {
		body = dlimb(Vector3.new(1, 1, 2.2), color, model),
		head = dlimb(Vector3.new(0.9, 0.9, 0.9), color, model),
		tail = dlimb(Vector3.new(0.2, 0.2, 0.9), color, model),
		legs = {
			dlimb(Vector3.new(0.25, 0.8, 0.25), color, model),
			dlimb(Vector3.new(0.25, 0.8, 0.25), color, model),
			dlimb(Vector3.new(0.25, 0.8, 0.25), color, model),
			dlimb(Vector3.new(0.25, 0.8, 0.25), color, model),
		},
		leash = dlimb(Vector3.new(1, 0.15, 0.15), Color3.fromRGB(70, 55, 40), model),
		phase = rng:NextNumber(0, math.pi * 2),
		owner = owner,
	}

	local eye = Instance.new("Decal")
	eye.Texture = "rbxasset://textures/face.png"
	eye.Face = Enum.NormalId.Front
	eye.Parent = dog.head

	model.Parent = npcFolder
	return dog
end

local function updateDog(dog: Dog, dt: number)
	-- собака держится впереди-слева от хозяина
	local root = dog.owner:GetPivot()
	local fwd = root.LookVector
	local left = Vector3.new(-fwd.Z, 0, fwd.X)
	local flatFwd = Vector3.new(fwd.X, 0, fwd.Z)
	if flatFwd.Magnitude > 0.01 then
		flatFwd = flatFwd.Unit
	end
	local sway = math.sin(dog.phase) * 0.6
	local pos = root.Position + flatFwd * 3 + Vector3.new(-fwd.Z, 0, fwd.X) * (2 + sway)
	local ground = 0.02
	local yaw = math.atan2(-flatFwd.X, -flatFwd.Z)

	dog.phase += dt * 8
	local base = CFrame.new(pos.X, ground, pos.Z) * CFrame.Angles(0, yaw, 0)
	dog.body.CFrame = base * CFrame.new(0, 1.35, 0)
	dog.head.CFrame = base * CFrame.new(0, 1.85, -1.3)
	dog.tail.CFrame = base * CFrame.new(0, 1.7, 1.35) * CFrame.Angles(math.rad(35), math.sin(dog.phase * 2) * 0.6, 0)
	for i, leg in dog.legs do
		local phaseShift = ((i - 1) % 2 == 0) and 1 or -1
		leg.CFrame = base
			* CFrame.new((i <= 2 and -0.35 or 0.35), 0.9, (i % 2 == 1 and -0.7 or 0.7))
			* CFrame.Angles(math.rad(26) * phaseShift * math.sin(dog.phase), 0, 0)
			* CFrame.new(0, -0.4, 0)
	end

	-- поводок от руки хозяина к ошейнику
	local hand = dog.owner:FindFirstChild("RightHand")
	local handPos = (hand and hand:IsA("BasePart") and hand.Position)
		or (root.Position + Vector3.new(0, 3.3, 0) + flatFwd)
	local collar = base * Vector3.new(0, 1.5, -0.9)
	local dir = collar - handPos
	local dist = math.max(dir.Magnitude, 0.5)
	local mid = (handPos + collar) / 2
	dog.leash.Size = Vector3.new(dist, 0.15, 0.15)
	dog.leash.CFrame = CFrame.lookAt(mid, collar) * CFrame.Angles(0, math.rad(-90), 0)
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

local function redAhead(origin: Vector3, flatLook: Vector3): boolean
	for _, signal in CollectionService:GetTagged("TrafficSignal") do
		if signal:IsA("BasePart") and signal:GetAttribute("Signal") == "Red" then
			local rel = Vector3.new(signal.Position.X - origin.X, 0, signal.Position.Z - origin.Z)
			local dist = rel.Magnitude
			if dist < 22 and dist > 6 and rel.Unit:Dot(flatLook) > 0.65 then
				local face = signal.CFrame.LookVector
				local faceFlat = Vector3.new(face.X, 0, face.Z)
				if faceFlat.Magnitude > 0.1 and faceFlat.Unit:Dot(-flatLook) > 0.5 then
					return true
				end
			end
		end
	end
	return false
end

local function updateBus(bus: Bus, dt: number)
	local total = math.abs(bus.to - bus.from)
	local sample = bus.t % (total * 2)
	local alongNow
	if sample <= total then
		alongNow = bus.from + (bus.to - bus.from) * (sample / total)
	else
		alongNow = bus.to - (bus.to - bus.from) * ((sample - total) / total)
	end
	local travel = (bus.to > bus.from) and 1 or -1
	local forward = if sample <= total then travel else -travel
	local origin = if bus.axis == "Z" then Vector3.new(bus.offset, 4.2, alongNow) else Vector3.new(alongNow, 4.2, bus.offset)
	local look = if bus.axis == "Z" then Vector3.new(0, 0, forward) else Vector3.new(forward, 0, 0)
	if not redAhead(origin, look) then
		bus.t = (bus.t + bus.speed * dt) % (total * 2)
	end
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

-- Для статус-табло: сколько ходоков реально движется
function NPC.WalkingStats(): (number, number)
	local moving, total = 0, 0
	for _, w in walkerRoots do
		if w.model.Parent then
			total += 1
			if w.humanoid.MoveDirection.Magnitude > 0.05 then
				moving += 1
			end
		end
	end
	return moving, total
end

function NPC.Start()
	if npcFolder then
		return
	end
	npcFolder = Instance.new("Folder")
	npcFolder.Name = "NPC"
	npcFolder.Parent = workspace

	-- Ходоки по петлям и линиям
	for _, loop in Config.NPC.Loops do
		for _ = 1, Config.NPC.PerLoop do
			local seg = rng:NextInteger(1, #loop)
			local rig, humanoid = NPC.makeHuman(loop[seg], rng:NextNumber(0, math.pi * 2))
			local prop = pickProp()
			if prop then
				attachProp(rig, prop)
			end
			NPC.bindChat(rig)
			startWalker(rig, humanoid, loop, false)
		end
	end
	for _, line in Config.NPC.PingPong do
		for _ = 1, Config.NPC.PerPingPong do
			local rig, humanoid = NPC.makeHuman(line[1], rng:NextNumber(0, math.pi * 2))
			local prop = pickProp()
			if prop then
				attachProp(rig, prop)
			end
			NPC.bindChat(rig)
			startWalker(rig, humanoid, line, true)
		end
	end

	-- Выгульщики собак (медленнее, с собакой)
	for _, line in Config.NPC.DogWalkers do
		local rig, humanoid = NPC.makeHuman(line[1], 0, rng:NextNumber(4.5, 5.5))
		attachProp(rig, "bag")
		NPC.bindChat(rig)
		startWalker(rig, humanoid, line, true)
		table.insert(dogs, makeDog(rig))
	end

	-- Стоящие следят головой за ближайшим игроком
	local watchers: { { rig: Model, neck: Motor6D } } = {}
	local function watch(rig: Model)
		local n = rig:FindFirstChild("Neck", true)
		if n and n:IsA("Motor6D") then
			table.insert(watchers, { rig = rig, neck = n })
		end
	end

	-- Сидящие на лавках
	for _, s in Config.NPC.Sitters do
		local pos, yawDeg = s[1], s[2]
		local rig, humanoid = NPC.makeHuman(pos, math.rad(yawDeg))
		NPC.bindChat(rig)
		playIdle(humanoid)
		task.delay(0.8, function()
			if rig.Parent then
				humanoid.Sit = true
				local hrp = rig:FindFirstChild("HumanoidRootPart")
				if hrp and hrp:IsA("BasePart") then
					hrp.Anchored = true
				end
			end
		end)
	end

	-- Разговоры парами: стоят лицом к лицу
	for _, pair in Config.NPC.TalkPairs do
		local pa, pb = pair[1], pair[2]
		local dir = (pb - pa).Unit
		local yawA = math.atan2(-dir.X, -dir.Z)
		local rigA, humA = NPC.makeHuman(pa, yawA)
		local rigB, humB = NPC.makeHuman(pb, yawA + math.pi)
		NPC.bindChat(rigA)
		NPC.bindChat(rigB)
		playIdle(humA)
		playIdle(humB)
		attachProp(rigA, "bag")
		watch(rigA)
		watch(rigB)
	end

	-- Очередь на остановках
	for _, q in Config.NPC.BusQueue do
		local pos, yawDeg = q[1], q[2]
		local rig, humanoid = NPC.makeHuman(pos, math.rad(yawDeg))
		NPC.bindChat(rig)
		playIdle(humanoid)
		if rng:NextInteger(0, 1) == 0 then
			attachProp(rig, "briefcase")
		end
		watch(rig)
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

	-- Собаки и автобусы обновляются в своём темпе (20 Гц)
	local UPDATE_RATE = 1 / 20
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < UPDATE_RATE then
			return
		end
		local step = acc
		acc = 0
		for _, anim in r6walkAnims do
			local moving = anim.humanoid.MoveDirection.Magnitude > 0.1
			if moving then
				anim.phase += step * math.max(anim.humanoid.WalkSpeed, 6) * 1.5
			end
			local swing = moving and math.rad(30) * math.sin(anim.phase) or 0
			if anim.shoulders[1] then
				anim.shoulders[1].DesiredAngle = swing
			end
			if anim.shoulders[2] then
				anim.shoulders[2].DesiredAngle = -swing
			end
			if anim.hips[1] then
				anim.hips[1].DesiredAngle = -swing
			end
			if anim.hips[2] then
				anim.hips[2].DesiredAngle = swing
			end
		end
		local playerRoots: { Vector3 } = {}
		for _, pl in Players:GetPlayers() do
			local ch = pl.Character
			local rt = ch and ch:FindFirstChild("HumanoidRootPart")
			if rt and rt:IsA("BasePart") then
				table.insert(playerRoots, rt.Position)
			end
		end
		for _, walker in walkerRoots do
			local root = walker.model:FindFirstChild("HumanoidRootPart")
			local humanoid = walker.humanoid
			if not root or not root:IsA("BasePart") or not humanoid.Parent then
				continue
			end
			local yieldNow = false
			for _, cab in CollectionService:GetTagged("BlackCab") do
				if cab:IsA("Model") then
					local chassis = cab.PrimaryPart
					if chassis and chassis:IsA("BasePart") then
						local velocity = chassis.AssemblyLinearVelocity
						local flatVel = Vector3.new(velocity.X, 0, velocity.Z)
						if flatVel.Magnitude > 8 then
							local rel = Vector3.new(root.Position.X - chassis.Position.X, 0, root.Position.Z - chassis.Position.Z)
							if rel.Magnitude < 16 and rel.Unit:Dot(flatVel.Unit) > 0.25 then
								yieldNow = true
								break
							end
						end
					end
				end
			end
			if not yieldNow then
				local move = humanoid.MoveDirection
				local flatMove = Vector3.new(move.X, 0, move.Z)
				if flatMove.Magnitude < 0.15 then
					local look = root.CFrame.LookVector
					flatMove = Vector3.new(look.X, 0, look.Z)
				end
				if flatMove.Magnitude > 0.1 then
					local moveUnit = flatMove.Unit
					for _, signal in CollectionService:GetTagged("TrafficSignal") do
						if signal:IsA("BasePart") then
							local state = signal:GetAttribute("Signal")
							if state == "Red" or state == "Yellow" then
								local rel = Vector3.new(signal.Position.X - root.Position.X, 0, signal.Position.Z - root.Position.Z)
								if rel.Magnitude < 14 and rel.Magnitude > 2 and rel.Unit:Dot(moveUnit) > 0.45 then
									local face = signal.CFrame.LookVector
									local faceFlat = Vector3.new(face.X, 0, face.Z)
									if faceFlat.Magnitude > 0.1 and faceFlat.Unit:Dot(-rel.Unit) > 0.5 then
										yieldNow = true
										break
									end
								end
							end
						end
					end
				end
			end
			if yieldNow and not walker.yielding then
				walker.yielding = true
				humanoid.WalkSpeed = 0
			elseif not yieldNow and walker.yielding then
				walker.yielding = false
				humanoid.WalkSpeed = walker.speed
			end
		end
		for _, w in watchers do
			local root = w.rig:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local best: Vector3? = nil
				local bestDist = 9
				for _, pp in playerRoots do
					local d = (pp - root.Position).Magnitude
					if d < bestDist then
						bestDist = d
						best = pp
					end
				end
				if best then
					local delta = best - root.Position
					local flat = Vector3.new(delta.X, 0, delta.Z)
					if flat.Magnitude > 1 then
						local pitch = math.atan2(delta.Y - 1.5, flat.Magnitude)
						w.neck.DesiredAngle = math.clamp(-pitch, -0.45, 0.45)
					end
				else
					w.neck.DesiredAngle = 0
				end
			end
		end
		for _, dog in dogs do
			updateDog(dog, step)
		end
		for _, b in buses do
			updateBus(b, step)
		end
	end)
end

return NPC
