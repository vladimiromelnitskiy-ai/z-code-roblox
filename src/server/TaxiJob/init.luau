-- Одна оплачиваемая поездка за смену: подача, посадка, адрес, тариф из Config.Economy.Taxi.
-- Деньги живут в атрибуте игрока до конца сервера. DataStore нет.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Money = require(script.Parent:WaitForChild("Money"))
local Cab = require(script.Parent:WaitForChild("Cab"))
local NPC = require(script.Parent:WaitForChild("NPC"))

local TaxiJob = {}

type Session = {
	cab: Model,
	pickup: Vector3,
	dropoff: Vector3,
	tripDistance: number,
	phase: string,
	still: number,
	meterAcc: number,
	probeAcc: number,
	scraped: boolean,
	hard: boolean,
	paid: boolean,
	npc: Model?,
	marker: Model?,
	ring: BasePart?,
	beacon: BasePart?,
	markerLabel: TextLabel?,
	questIndex: number,
}

local sessions: { [Player]: Session } = {}
local questGivers: { [number]: Model } = {}
local spawnQuestGiver: (number) -> Model?
local returnHandler: ((Player) -> ())? = nil
local started = false
local rng = Random.new()

local GOLD = Color3.fromRGB(250, 200, 60)

local function flatDistance(a: Vector3, b: Vector3): number
	return (Vector3.new(a.X - b.X, 0, a.Z - b.Z)).Magnitude
end

local function setMeters(player: Player, meters: number)
	player:SetAttribute("JobMeters", math.floor(meters + 0.5))
end

local function makeMarker(text: string): (Model, BasePart, BasePart, TextLabel)
	local model = Instance.new("Model")
	model.Name = "JobMarker"

	local ring = Instance.new("Part")
	ring.Name = "Ring"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.4, 14, 14)
	ring.Color = GOLD
	ring.Material = Enum.Material.Neon
	ring.Transparency = 1
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanTouch = false
	ring.CanQuery = false
	ring.Parent = model

	local beacon = Instance.new("Part")
	beacon.Name = "Beacon"
	beacon.Size = Vector3.new(1.2, 16, 1.2)
	beacon.Color = GOLD
	beacon.Material = Enum.Material.Neon
	beacon.Transparency = 0.15
	beacon.Anchored = true
	beacon.CanCollide = false
	beacon.CanTouch = false
	beacon.CanQuery = false
	beacon.Parent = model

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 56)
	gui.StudsOffset = Vector3.new(0, 10, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 600
	gui.Parent = beacon

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = GOLD
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.Parent = gui

	model.Parent = workspace
	return model, ring, beacon, label
end

local function placeMarker(session: Session, pos: Vector3, text: string)
	if session.ring then
		session.ring.CFrame = CFrame.new(pos.X, 0.6, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	end
	if session.beacon then
		session.beacon.CFrame = CFrame.new(pos.X, 9, pos.Z)
	end
	if session.markerLabel then
		session.markerLabel.Text = text
	end
end

local function passengerBillboard(rig: Model)
	local head = rig:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(180, 40)
	gui.StudsOffset = Vector3.new(0, 2.4, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 250
	gui.Parent = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "ЗАКАЗ"
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = gui
end

local function attachPassenger(rig: Model, chassis: BasePart)
	local hrp = rig:FindFirstChild("HumanoidRootPart")
	local humanoid = rig:FindFirstChildOfClass("Humanoid")
	if not hrp or not hrp:IsA("BasePart") then
		return
	end
	if humanoid then
		humanoid.PlatformStand = true
		humanoid.AutoRotate = false
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	end
	for _, part in rig:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.Massless = true
		end
	end
	rig:PivotTo(chassis.CFrame * CFrame.new(1.4, 1.15, 2.4))
	local weld = Instance.new("WeldConstraint")
	weld.Name = "PassengerWeld"
	weld.Part0 = chassis
	weld.Part1 = hrp
	weld.Parent = hrp
	hrp.Anchored = false
end

local function dropPassenger(session: Session)
	local rig = session.npc
	if not rig or not rig.Parent then
		return
	end
	local hrp = rig:FindFirstChild("HumanoidRootPart")
	local humanoid = rig:FindFirstChildOfClass("Humanoid")
	local weld = hrp and hrp:FindFirstChild("PassengerWeld")
	if weld then
		weld:Destroy()
	end
	if humanoid then
		humanoid.PlatformStand = false
	end
	local exitAt = session.dropoff + Vector3.new(6, 3, 0)
	rig:PivotTo(CFrame.new(exitAt))
	if hrp and hrp:IsA("BasePart") then
		hrp.Anchored = true
	end
	local passenger = rig
	local questIndex = session.questIndex
	task.delay(6, function()
		if passenger.Parent then
			passenger:Destroy()
		end
		if questGivers[questIndex] == passenger then
			questGivers[questIndex] = nil
			spawnQuestGiver(questIndex)
		end
	end)
	session.npc = nil
end

local function probe(session: Session, chassis: BasePart)
	local speed = Cab.flatSpeed(session.cab)
	if speed < Config.Job.ScrapeSpeed then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { session.cab }
	if session.npc then
		table.insert(ignore, session.npc)
	end
	if session.marker then
		table.insert(ignore, session.marker)
	end
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true

	local look = chassis.CFrame.LookVector
	local right = chassis.CFrame.RightVector
	local front = (chassis.CFrame * CFrame.new(0, 0, -chassis.Size.Z / 2)).Position
	local sideL = (chassis.CFrame * CFrame.new(-chassis.Size.X / 2, 0, 0)).Position
	local sideR = (chassis.CFrame * CFrame.new(chassis.Size.X / 2, 0, 0)).Position
	local casts = {
		{ front, look * 2.6 },
		{ sideL, -right * 1.6 },
		{ sideR, right * 1.6 },
	}
	for _, cast in casts do
		local hit = workspace:Raycast(cast[1], cast[2], params)
		if hit and hit.Normal.Y < 0.7 then
			session.scraped = true
			if speed >= Config.Job.CrashSpeed then
				session.hard = true
			end
			return
		end
	end
end

local function pay(player: Player, session: Session): string
	local taxi = Config.Economy.Taxi
	local amount = taxi.BaseFare + session.tripDistance * taxi.PerStud
	local note: string
	if session.hard then
		amount *= 1 - taxi.CrashPenalty
		note = "Сильный удар срезал оплату вдвое."
	elseif session.scraped then
		note = "Были столкновения, надбавки нет."
	else
		amount *= 1 + taxi.SmoothBonus
		note = "Надбавка за спокойную поездку."
	end
	local pounds = math.max(0, math.floor(amount + 0.5))
	Money.add(player, pounds)
	return string.format("Оплата %d %s. %s", pounds, Config.Economy.CurrencySymbol, note)
end

local function destroyMarker(session: Session)
	if session.marker then
		session.marker:Destroy()
		session.marker = nil
		session.ring = nil
		session.beacon = nil
		session.markerLabel = nil
	end
end

local function finish(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil
	if session.npc and session.npc.Parent then
		session.npc:Destroy()
	end
	destroyMarker(session)
	if returnHandler then
		returnHandler(player)
	end
	player:SetAttribute("JobPhase", "")
	player:SetAttribute("JobMeters", -1)
	player:SetAttribute("JobBlip", nil)
	local questIndex = session.questIndex
	task.delay(1, function()
		spawnQuestGiver(questIndex)
	end)
	if session.paid then
		local hint = player:GetAttribute("JobHint")
		local prefix = if typeof(hint) == "string" then hint else ""
		player:SetAttribute("JobHint", prefix .. " Кэб на стоянке.")
	else
		player:SetAttribute("JobHint", "Смена завершена. Кэб на стоянке.")
	end
end

local function step(player: Player, session: Session, dt: number)
	local cab = session.cab
	local chassis = cab.PrimaryPart
	if not cab.Parent or not chassis or not chassis:IsA("BasePart") then
		finish(player)
		return
	end
	if session.paid then
		return
	end

	local target = if session.phase == "pickup" then session.pickup else session.dropoff
	local distance = flatDistance(chassis.Position, target)
	session.meterAcc += dt
	if session.meterAcc >= 0.25 then
		session.meterAcc = 0
		setMeters(player, distance)
	end

	if session.phase == "pickup" then
		return
	end

	local speed = Cab.flatSpeed(cab)
	if distance <= Config.Job.StopRadius and speed <= Config.Job.StopSpeed then
		session.still += dt
	else
		session.still = 0
	end

	if session.phase == "dropoff" then
		session.probeAcc += dt
		if session.probeAcc >= 0.2 then
			session.probeAcc = 0
			probe(session, chassis)
		end
	end

	if session.still < Config.Job.BoardSeconds then
		return
	end

	session.paid = true
	dropPassenger(session)
	destroyMarker(session)
	local text = pay(player, session)
	player:SetAttribute("JobPhase", "paid")
	player:SetAttribute("JobHint", text)
	player:SetAttribute("JobMeters", -1)
end

function TaxiJob.IsBusy(player: Player): boolean
	return sessions[player] ~= nil
end

function TaxiJob.SetReturnHandler(handler: (Player) -> ())
	returnHandler = handler
end

function spawnQuestGiver(index: number): Model?
	local route = Config.Job.Routes[index]
	if not route then
		return nil
	end
	local existing = questGivers[index]
	if existing and existing.Parent then
		return existing
	end
	local rig, humanoid = NPC.makeHuman(route.Pickup, math.pi)
	rig.Name = "QuestNPC"
	rig:SetAttribute("QuestIndex", index)
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
	NPC.playIdle(humanoid)
	for _, part in rig:GetDescendants() do
		if part:IsA("BasePart") then
			local solid = part.Name == "UpperTorso" or part.Name == "LowerTorso" or part.Name == "Torso"
			part.CanCollide = solid
			part.CanTouch = true
		end
	end
	local root = rig:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.Anchored = false
	end
	passengerBillboard(rig)

	local host = if root and root:IsA("BasePart") then root else rig:FindFirstChild("Head")
	if host and host:IsA("BasePart") then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "RidePrompt"
		prompt.ActionText = "Поговорить"
		prompt.ObjectText = "Заказ"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = host
		prompt.Triggered:Connect(function(player)
			local session = sessions[player]
			if session and session.npc == rig and session.phase == "pickup" then
				TaxiJob.Accept(player)
				return
			end
			local remotes = ReplicatedStorage:FindFirstChild("Remotes")
			local talk = remotes and remotes:FindFirstChild("Talk")
			if talk and talk:IsA("RemoteEvent") then
				talk:FireClient(player, "Мне нужно такси. Устройтесь в таксопарке, это жёлтое здание.", "понял", "уже иду")
			end
		end)
	end

	questGivers[index] = rig
	return rig
end

function TaxiJob.Begin(player: Player, cab: Model): boolean
	if sessions[player] then
		return false
	end
	local routes = Config.Job.Routes
	local index = rng:NextInteger(1, #routes)
	local route = routes[index]
	local pickup = route.Pickup
	local dropoff = route.Dropoff

	Money.ensure(player)

	local rig = spawnQuestGiver(index)
	if not rig then
		return false
	end
	local ride = rig:FindFirstChild("RidePrompt", true)
	if ride and ride:IsA("ProximityPrompt") then
		ride.ActionText = "Поехать"
		ride.Enabled = true
	end

	local session: Session = {
		cab = cab,
		pickup = pickup,
		dropoff = dropoff,
		tripDistance = flatDistance(pickup, dropoff),
		phase = "pickup",
		still = 0,
		meterAcc = 0,
		probeAcc = 0,
		scraped = false,
		hard = false,
		paid = false,
		npc = rig,
		questIndex = index,
	}
	sessions[player] = session
	local marker, ring, beacon, label = makeMarker("КЛИЕНТ")
	session.marker = marker
	session.ring = ring
	session.beacon = beacon
	session.markerLabel = label
	placeMarker(session, pickup, "КЛИЕНТ")

	player:SetAttribute("JobPhase", "pickup")
	player:SetAttribute("JobHint", "Заказ на карте. Подъедьте и нажмите E")
	player:SetAttribute("JobBlip", pickup)
	local chassis = cab.PrimaryPart
	local from = if chassis and chassis:IsA("BasePart") then chassis.Position else pickup
	setMeters(player, flatDistance(from, pickup))

	local humanoidNow = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoidNow then
		humanoidNow.Died:Once(function()
			finish(player)
		end)
	end
	return true
end

function TaxiJob.Accept(player: Player)
	local session = sessions[player]
	if not session or session.phase ~= "pickup" or session.paid then
		return
	end
	local chassis = session.cab.PrimaryPart
	local speed = Cab.flatSpeed(session.cab)
	local distance = if chassis and chassis:IsA("BasePart")
		then flatDistance(chassis.Position, session.pickup)
		else 999
	if distance > Config.Job.StopRadius or speed > Config.Job.StopSpeed then
		player:SetAttribute("JobHint", "Подгоните кэб к пассажиру и снова нажмите E")
		return
	end
	if session.npc and chassis and chassis:IsA("BasePart") then
		attachPassenger(session.npc, chassis)
	end
	local ride = session.npc and session.npc:FindFirstChild("RidePrompt", true)
	if ride and ride:IsA("ProximityPrompt") then
		ride.Enabled = false
	end
	session.phase = "dropoff"
	session.still = 0
	session.scraped = false
	session.hard = false
	if not session.marker then
		local marker, ring, beacon, label = makeMarker("АДРЕС")
		session.marker = marker
		session.ring = ring
		session.beacon = beacon
		session.markerLabel = label
	end
	placeMarker(session, session.dropoff, "АДРЕС")
	player:SetAttribute("JobPhase", "dropoff")
	player:SetAttribute("JobHint", "Пассажир в салоне. Остановитесь у адреса")
	player:SetAttribute("JobBlip", session.dropoff)
	if chassis and chassis:IsA("BasePart") then
		setMeters(player, flatDistance(chassis.Position, session.dropoff))
	end
end

function TaxiJob.Finish(player: Player)
	finish(player)
end

function TaxiJob.Start()
	if started then
		return
	end
	started = true

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local endShift = remotes:WaitForChild("EndShift")
	if endShift:IsA("RemoteEvent") then
		endShift.OnServerEvent:Connect(function(player)
			finish(player)
		end)
	end

	RunService.Heartbeat:Connect(function(dt)
		local players: { Player } = {}
		for player in sessions do
			table.insert(players, player)
		end
		for _, player in players do
			local session = sessions[player]
			if session then
				step(player, session, dt)
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		finish(player)
	end)

	for index = 1, #Config.Job.Routes do
		spawnQuestGiver(index)
	end
end

return TaxiJob
