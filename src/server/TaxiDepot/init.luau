-- Таксопарк: здание с интерьером и стойкой регистрации, парковка кэбов,
-- найм через ProximityPrompt, катсцена (клиент) и телепорт в кэб.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Cab = require(script.Parent:WaitForChild("Cab"))
local Money = require(script.Parent:WaitForChild("Money"))
local NPC = require(script.Parent:WaitForChild("NPC"))
local TaxiJob = require(script.Parent:WaitForChild("TaxiJob"))

local TaxiDepot = {}

local depotModel
local parkedCabs: { Model } = {}
local inCutscene: { [Player]: boolean } = {}
local deskTopPart: Part? = nil
local entranceSignPart: Part? = nil
local clerkPart: BasePart? = nil

local WALL = Color3.fromRGB(196, 178, 150)
local WALL_DARK = Color3.fromRGB(150, 132, 108)
local FLOOR = Color3.fromRGB(120, 116, 110)

local function part(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = depotModel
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
	return part(Vector3.new(height, diameter, diameter), cf, color, material)
end

local function ball(x: number, y: number, z: number, diameter: number, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(diameter, diameter, diameter)
	p.CFrame = CFrame.new(x, y, z)
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.Parent = depotModel
	return p
end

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

local function buildBuilding()
	local D = Config.Depot
	local cx, cz = D.BuildingCenter.X, D.BuildingCenter.Z
	local w, h, d = D.BuildingSize.X, D.BuildingSize.Y, D.BuildingSize.Z
	local floorTop = 0

	local PANEL = Color3.fromRGB(205, 205, 208)
	local PANEL_DARK = Color3.fromRGB(90, 94, 100)
	local GLASS = Color3.fromRGB(150, 176, 188)

	-- Пол вровень с улицей: плитка только рисунок, ходить по земле карты.
	local tiles = box(cx, 0.04, cz, w - 2.2, 0.06, d - 2.2, Color3.fromRGB(214, 214, 210), Enum.Material.Concrete)
	tiles.CanCollide = false
	tiles.CanTouch = false

	local roof = box(cx, h + 0.35, cz, w + 1.2, 0.6, d + 1.2, PANEL_DARK, Enum.Material.SmoothPlastic)
	roof.Name = "DepotRoof"

	-- Северная стена сплошная. Боковые: подоконник, стекло, верх.
	box(cx, h / 2, cz - d / 2, w, h, 1, PANEL, Enum.Material.Metal)
	for _, sx in { -1, 1 } do
		local x = cx + sx * (w / 2)
		box(x, 1.4, cz, 1, 2.8, d, PANEL, Enum.Material.Metal)
		local window = box(x, 6.2, cz, 0.35, 6.2, d - 2, GLASS, Enum.Material.Glass)
		window.Transparency = 0.35
		box(x, 10.6, cz, 1, 2.8, d, PANEL, Enum.Material.Metal)
	end

	-- Южный фасад: стекло по бокам, проём 8×8 по центру, перемычка выше двери.
	local openingW = D.DoorGap
	local openingH = 8
	local jamb = (w - openingW) / 2
	local wallZ = cz + d / 2
	for _, sx in { -1, 1 } do
		local segCX = cx + sx * (openingW / 2 + jamb / 2)
		local pane = box(segCX, h / 2, wallZ, jamb - 0.4, h, 0.4, GLASS, Enum.Material.Glass)
		pane.Transparency = 0.28
	end
	local headerH = h - openingH
	box(cx, openingH + headerH / 2, wallZ, openingW, headerH, 0.5, PANEL_DARK, Enum.Material.Metal)

	local leafW = 3.2
	local hingeX = cx - openingW / 2 + 0.15
	local hinge = CFrame.new(hingeX, openingH / 2, wallZ + 0.35)
	local door = part(
		Vector3.new(leafW, openingH - 0.4, 0.16),
		hinge * CFrame.Angles(0, math.rad(-75), 0) * CFrame.new(leafW / 2, 0, 0),
		GLASS,
		Enum.Material.Glass
	)
	door.Name = "DepotDoor"
	door.Transparency = 0.25
	door.CanCollide = false
	door.CanTouch = false
	door.CanQuery = false

	for _, desc in depotModel:GetDescendants() do
		if desc:IsA("BasePart") then
			local pos = desc.Position
			local inGap = math.abs(pos.X - cx) < openingW / 2 - 0.35
			local inHeight = pos.Y > 0.45 and pos.Y < openingH - 0.25
			local inThickness = math.abs(pos.Z - wallZ) < 2.2
			if inGap and inHeight and inThickness then
				desc.CanCollide = false
				desc.CanTouch = false
			end
		end
	end

	-- Козырёк выше проёма. Столбики снаружи створа.
	local canopy = box(cx, openingH + 1.15, wallZ + 2.1, openingW + 4, 0.35, 3.4, PANEL_DARK, Enum.Material.Metal)
	canopy.Name = "Canopy"
	for _, px in { cx - openingW / 2 - 1.6, cx + openingW / 2 + 1.6 } do
		pole(px, 4.4, wallZ + 3.2, 8.6, 0.4, PANEL_DARK, Enum.Material.Metal)
	end
	local lightbox = box(cx, openingH + 1.15, wallZ + 3.7, 10, 1.6, 0.28, Color3.fromRGB(24, 24, 26))
	entranceSignPart = lightbox
	surfaceText(lightbox, "Таксопарк", Enum.NormalId.Front, Color3.fromRGB(250, 200, 60))
	surfaceText(lightbox, "Таксопарк", Enum.NormalId.Back, Color3.fromRGB(250, 200, 60))

	pole(cx - 4.5, h + 1.5, cz, 2.2, 0.35, PANEL_DARK, Enum.Material.Metal)
	pole(cx + 4.5, h + 1.5, cz, 2.2, 0.35, PANEL_DARK, Enum.Material.Metal)
	local roofSign = box(cx, h + 2.5, cz, 12, 2.2, 0.45, Color3.fromRGB(250, 200, 40))
	surfaceText(roofSign, "Таксопарк", Enum.NormalId.Front, Color3.fromRGB(20, 20, 22))
	surfaceText(roofSign, "Таксопарк", Enum.NormalId.Back, Color3.fromRGB(20, 20, 22))

	local lamp = box(cx, h - 0.55, cz, 1.4, 0.25, 1.4, Color3.fromRGB(255, 244, 220), Enum.Material.Neon)
	lamp.Name = "LobbyLamp"
	local light = Instance.new("PointLight")
	light.Range = 22
	light.Brightness = 1.4
	light.Color = Color3.fromRGB(255, 244, 220)
	light.Parent = lamp

	local logoWall = box(cx, 7.2, cz - d / 2 + 0.7, 8, 2.2, 0.2, Color3.fromRGB(24, 24, 26))
	surfaceText(logoWall, "THE BLACK CAB", Enum.NormalId.Back, Color3.fromRGB(250, 200, 60))

	local dx, dz = D.Desk.X, D.Desk.Z
	box(dx, 1.55, dz, 8, 3.1, 2.2, Color3.fromRGB(35, 38, 44), Enum.Material.SmoothPlastic)
	deskTopPart = box(dx, 3.2, dz, 8.4, 0.22, 2.5, Color3.fromRGB(235, 235, 238), Enum.Material.Marble)
	local paper = box(dx, 3.36, dz, 1.5, 0.05, 1.1, Color3.fromRGB(245, 242, 232))
	paper.Name = "Contract"
	paper.CanCollide = false
	surfaceText(paper, "ДОГОВОР", Enum.NormalId.Top, Color3.fromRGB(40, 40, 48))
	local deskSign = box(dx, 2.3, dz + 1.2, 3.6, 0.7, 0.12, Color3.fromRGB(35, 38, 44))
	deskSign.CanCollide = false
	surfaceText(deskSign, "РЕГИСТРАЦИЯ", Enum.NormalId.Front, Color3.fromRGB(250, 200, 60))
	surfaceText(deskSign, "РЕГИСТРАЦИЯ", Enum.NormalId.Back, Color3.fromRGB(250, 200, 60))

	for _, sx in { -1, 1 } do
		local bx = cx + sx * 8
		local bz = cz + 1
		box(bx, 0.85, bz, 5.2, 0.45, 2, Color3.fromRGB(58, 78, 112), Enum.Material.Fabric)
		box(bx, 1.7, bz + 0.85, 5.2, 1.3, 0.35, Color3.fromRGB(58, 78, 112), Enum.Material.Fabric)
		box(bx, 0.4, bz - 0.85, 5.2, 0.8, 0.28, Color3.fromRGB(50, 52, 58), Enum.Material.Metal)
	end

	local runner = box(cx, 0.07, cz + 2.2, 3.2, 0.04, 8, Color3.fromRGB(92, 28, 32))
	runner.CanCollide = false
	runner.CanTouch = false

	for _, px in { cx - 16, cx + 16 } do
		pole(px, 0.7, cz + 5, 1.4, 1.3, Color3.fromRGB(60, 62, 66), Enum.Material.Metal)
		ball(px, 2, cz + 5, 1.6, Color3.fromRGB(70, 125, 60), Enum.Material.Grass)
	end

	local clerk, clerkHumanoid = NPC.makeHuman(
		Vector3.new(D.Clerk.X, floorTop, D.Clerk.Z),
		math.pi,
		nil,
		Color3.fromRGB(255, 220, 185),
		Color3.fromRGB(240, 240, 235),
		Color3.fromRGB(45, 45, 55)
	)
	clerk.Name = "Clerk"
	clerk.Parent = depotModel
	NPC.playIdle(clerkHumanoid)
	for _, limb in clerk:GetDescendants() do
		if limb:IsA("BasePart") then
			limb.CanCollide = false
			limb.CanTouch = false
		end
	end
	local clerkRoot = clerk:FindFirstChild("HumanoidRootPart")
	if clerkRoot and clerkRoot:IsA("BasePart") then
		clerkRoot.Anchored = true
	end
	local counter = part(Vector3.new(4, 3, 2), CFrame.new(cx, 2, dz + 3.2), PANEL_DARK)
	counter.Name = "HireSpot"
	counter.Transparency = 1
	counter.CanCollide = false
	counter.CanTouch = false
	counter.CanQuery = true
	clerkPart = counter
end

local function buildParking()
	local P = Config.Depot.Parking
	local asphalt = Color3.fromRGB(52, 52, 56)

	box(P.Center.X, 0.15, P.Center.Z, P.Size.X, 0.3, P.Size.Y, asphalt, Enum.Material.Asphalt)

	-- Разметка мест
	for _, spotX in P.SpotX do
		for _, lineOffset in { -6, 6 } do
			local line = box(
				spotX + lineOffset,
				0.32,
				P.SpotZ,
				0.4,
				0.06,
				8,
				Color3.fromRGB(235, 235, 225),
				Enum.Material.SmoothPlastic
			)
			line.CanCollide = false
		end
	end

	-- Арка по южному краю стоянки, только над кэбами, не через холл.
	local gateZ = P.Center.Z + P.Size.Y / 2 + 3
	local halfGate = P.Size.X / 2 - 2
	for _, gx in { P.Center.X - halfGate, P.Center.X + halfGate } do
		part(Vector3.new(2.4, 9, 2.4), CFrame.new(gx, 4.9, gateZ), Color3.fromRGB(150, 78, 58), Enum.Material.Brick)
		ball(gx, 9.8, gateZ, 2, Color3.fromRGB(196, 40, 40), Enum.Material.SmoothPlastic)
	end
	local beam = part(
		Vector3.new(halfGate * 2, 2.2, 2),
		CFrame.new(P.Center.X, 10.4, gateZ),
		Color3.fromRGB(24, 24, 26),
		Enum.Material.SmoothPlastic
	)
	surfaceText(beam, "Таксопарк", Enum.NormalId.Front, Color3.fromRGB(250, 200, 40))
	surfaceText(beam, "Таксопарк", Enum.NormalId.Back, Color3.fromRGB(250, 200, 40))

	-- Зона выдачи автомобилей у первого места
	local issuePlate = part(
		Vector3.new(14, 0.08, 10),
		CFrame.new(P.SpotX[1] + 2, 0.42, P.SpotZ),
		Color3.fromRGB(60, 120, 70),
		Enum.Material.Neon
	)
	issuePlate.Transparency = 0.5
	issuePlate.CanCollide = false
	local issueSign =
		part(Vector3.new(0.3, 1.4, 5), CFrame.new(P.SpotX[1] + 9, 2.2, P.SpotZ - 12), Color3.fromRGB(24, 24, 26))
	surfaceText(issueSign, "ВЫДАЧА", Enum.NormalId.Front, Color3.fromRGB(120, 220, 130))

	-- Витринные кэбы: по одному каждого варианта + запасной классический
	for i, spotX in P.SpotX do
		local variant = Config.Cab.Variants[i] or Config.Cab.Variants[1]
		local cab = Cab.build(CFrame.new(spotX, 0.32, P.SpotZ) * CFrame.Angles(0, math.pi, 0), variant)
		cab.Parent = depotModel
		cab:SetAttribute("Variant", variant.Id)
		table.insert(parkedCabs, cab)
	end
end

local owned: { [Player]: Model } = {}

local function variantById(variantId: string)
	for _, variant in Config.Cab.Variants do
		if variant.Id == variantId then
			return variant
		end
	end
	return nil
end

local function seatPlayer(player: Player, cab: Model): boolean
	local seat = Cab.getSeat(cab)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not seat or not character or not humanoid or humanoid.Health <= 0 then
		return false
	end
	if seat.Occupant and seat.Occupant ~= humanoid then
		return false
	end
	character:PivotTo(seat.CFrame * CFrame.new(0, 3, 0))
	humanoid.Sit = true
	seat:Sit(humanoid)
	if seat.Occupant ~= humanoid then
		task.defer(function()
			if humanoid.Parent and humanoid.Health > 0 and not seat.Occupant then
				character:PivotTo(seat.CFrame * CFrame.new(0, 2, 0))
				seat:Sit(humanoid)
			end
		end)
	end
	return true
end

local function allocateCab(variant: { Id: string, Name: string, Desc: string, Color: { number }, MaxSpeed: number }): Model
	for _, cab in parkedCabs do
		local seat = Cab.getSeat(cab)
		local free = cab:GetAttribute("OwnerUserId") == nil
		if free and cab:GetAttribute("Variant") == variant.Id and seat and not seat.Occupant then
			return cab
		end
	end
	local parking = Config.Depot.Parking
	local extras = 0
	for _, existing in parkedCabs do
		if existing:GetAttribute("SpawnedForHire") then
			extras += 1
		end
	end
	local cab = Cab.build(
		CFrame.new(parking.SpotX[1], 0.32, parking.SpotZ + 18 + extras * 20) * CFrame.Angles(0, math.pi, 0),
		variant
	)
	cab.Parent = depotModel
	cab:SetAttribute("Variant", variant.Id)
	cab:SetAttribute("SpawnedForHire", true)
	table.insert(parkedCabs, cab)
	return cab
end

local function releaseCab(player: Player)
	local cab = owned[player]
	owned[player] = nil
	if not cab or not cab.Parent then
		return
	end
	cab:SetAttribute("OwnerUserId", nil)
	if cab:GetAttribute("SpawnedForHire") then
		local seat = Cab.getSeat(cab)
		if seat and seat.Occupant then
			seat.Occupant.Sit = false
		end
		local index = table.find(parkedCabs, cab)
		if index then
			table.remove(parkedCabs, index)
		end
		cab:Destroy()
	else
		Cab.park(cab)
	end
end

local function returnCab(player: Player)
	local cab = owned[player]
	if not cab or not cab.Parent then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = Cab.getSeat(cab)
	local wasSeated = humanoid ~= nil and seat ~= nil and seat.Occupant == humanoid
	if wasSeated and humanoid then
		humanoid.Sit = false
		task.wait()
	end
	if not cab.Parent then
		return
	end
	Cab.park(cab)
	if wasSeated and character and character.Parent and humanoid and humanoid.Health > 0 then
		character:PivotTo(cab:GetPivot() * CFrame.new(0, 4, 8))
	end
end

local function claim(player: Player, cab: Model)
	owned[player] = cab
	cab:SetAttribute("OwnerUserId", player.UserId)
end

local function hireIntoVariant(player: Player, variantId: string)
	local variant = variantById(variantId)
	if not variant then
		return
	end

	local current = owned[player]
	if current and current.Parent then
		if TaxiJob.IsBusy(player) then
			seatPlayer(player, current)
			return
		end
		if current:GetAttribute("Variant") ~= variant.Id then
			releaseCab(player)
			current = nil
		end
	else
		owned[player] = nil
		current = nil
	end

	local cab = current or allocateCab(variant)
	claim(player, cab)
	if not seatPlayer(player, cab) then
		return
	end
	if not TaxiJob.Begin(player, cab) then
		return
	end

	local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
	local hired = remotesFolder and remotesFolder:FindFirstChild("Hired")
	if hired and hired:IsA("RemoteEvent") then
		hired:FireClient(player)
	end
end

local function isCharacterPart(inst: Instance): boolean
	local model = inst:FindFirstAncestorOfClass("Model")
	while model do
		if Players:GetPlayerFromCharacter(model) then
			return true
		end
		local parent = model.Parent
		if not parent then
			return false
		end
		model = parent:FindFirstAncestorOfClass("Model")
	end
	return false
end

-- Квартал под таксопарк. Чужие стены этого прямоугольника убираются,
-- земля и дороги шире 140 стадов остаются.
local function clearLot()
	local D = Config.Depot
	local P = D.Parking
	local minX = math.min(D.BuildingCenter.X - D.BuildingSize.X / 2, P.Center.X - P.Size.X / 2) - 3
	local maxX = math.max(D.BuildingCenter.X + D.BuildingSize.X / 2, P.Center.X + P.Size.X / 2) + 3
	local minZ = math.min(D.BuildingCenter.Z - D.BuildingSize.Z / 2, P.Center.Z - P.Size.Y / 2) - 3
	local maxZ = D.BuildingCenter.Z + D.BuildingSize.Z / 2 + 22
	local doomed: { Instance } = {}
	for _, inst in workspace:GetDescendants() do
		local own = depotModel ~= nil and inst:IsDescendantOf(depotModel)
		if inst:IsA("BasePart") and not own and inst.Name ~= "RoadX" and inst.Name ~= "RoadZ" and not isCharacterPart(inst) then
			if inst.Size.X <= 140 and inst.Size.Z <= 140 then
				local pos = inst.Position
				local half = inst.Size * 0.5
				local hits = pos.X + half.X > minX
					and pos.X - half.X < maxX
					and pos.Z + half.Z > minZ
					and pos.Z - half.Z < maxZ
					and pos.Y > -2
				if hits then
					table.insert(doomed, inst)
				end
			end
		end
	end
	for _, inst in doomed do
		inst:Destroy()
	end
	return #doomed
end

function TaxiDepot.Start()
	if depotModel then
		return
	end

	TaxiJob.SetReturnHandler(returnCab)

	Players.PlayerRemoving:Connect(function(player)
		TaxiJob.Finish(player)
		releaseCab(player)
	end)

	local cleared = clearLot()

	depotModel = Instance.new("Model")
	depotModel.Name = "TaxiDepot"
	depotModel.Parent = workspace

	local apron = Config.City.Spawn
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "DepotSpawn"
	spawnLoc.Size = Vector3.new(6, 0.4, 6)
	spawnLoc.CFrame = CFrame.new(apron.X, 0.3, apron.Z)
	spawnLoc.Anchored = true
	spawnLoc.Neutral = true
	spawnLoc.Duration = 0
	spawnLoc.Transparency = 1
	spawnLoc.CanCollide = false
	spawnLoc.Color = Color3.fromRGB(180, 180, 176)
	spawnLoc.Material = Enum.Material.Concrete
	spawnLoc.Parent = depotModel

	buildBuilding()
	buildParking()
	print(string.format("DEPOT ready cleared=%d door=8x%d", cleared, Config.Depot.DoorGap))
	task.delay(4, clearLot)
	task.delay(8, clearLot)

	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
	local signStart = remotesFolder:WaitForChild("SignStart")
	local hired = remotesFolder:WaitForChild("Hired")
	local signing: { [Player]: boolean } = {}

	local function hirePlayer(player: Player)
		if TaxiJob.IsBusy(player) then
			local current = owned[player]
			if current and current.Parent then
				seatPlayer(player, current)
			end
			return
		end
		local variant = Config.Cab.Variants[1]
		local current = owned[player]
		if not current or not current.Parent then
			current = allocateCab(variant)
		end
		claim(player, current)
		if not seatPlayer(player, current) then
			return
		end
		if not TaxiJob.Begin(player, current) then
			return
		end
		if hired:IsA("RemoteEvent") then
			hired:FireClient(player)
		end
	end

	local function pullToApron(player: Player)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not root:IsA("BasePart") or not humanoid or humanoid.SeatPart then
			return
		end
		local pos = root.Position
		local D = Config.Depot
		local cx, cz = D.BuildingCenter.X, D.BuildingCenter.Z
		local halfW, halfD = D.BuildingSize.X / 2, D.BuildingSize.Z / 2
		local south, north = cz + halfD, cz - halfD
		local west, east = cx - halfW, cx + halfW
		local oldSpawn = (Vector3.new(pos.X - 20, 0, pos.Z + 318)).Magnitude < 10 or pos.Y < 0
		local inWest = math.abs(pos.X - west) < 1.4 and pos.Z < south - 0.6 and pos.Z > north + 0.6
		local inEast = math.abs(pos.X - east) < 1.4 and pos.Z < south - 0.6 and pos.Z > north + 0.6
		local inNorth = math.abs(pos.Z - north) < 1.4 and math.abs(pos.X - cx) < halfW
		local inSouth = math.abs(pos.Z - south) < 1.4
			and math.abs(pos.X - cx) < halfW
			and math.abs(pos.X - cx) > D.DoorGap / 2 - 0.2
		if oldSpawn or inWest or inEast or inNorth or inSouth then
			local stand = Vector3.new(apron.X, 4, apron.Z)
			local door = Vector3.new(D.BuildingCenter.X, 4, D.BuildingCenter.Z)
			character:PivotTo(CFrame.lookAt(stand, door))
		end
	end
	local function standAtDoor(player: Player)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not root:IsA("BasePart") or not humanoid or humanoid.SeatPart then
			return
		end
		local stand = Vector3.new(apron.X, 4, apron.Z)
		local door = Vector3.new(Config.Depot.BuildingCenter.X, 4, Config.Depot.BuildingCenter.Z)
		character:PivotTo(CFrame.lookAt(stand, door))
	end

	for _, player in Players:GetPlayers() do
		pullToApron(player)
		task.delay(2, function()
			standAtDoor(player)
		end)
	end
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			task.defer(function()
				pullToApron(player)
			end)
			task.delay(2, function()
				standAtDoor(player)
			end)
		end)
	end)

	local promptHost = clerkPart
	local clerkModel = depotModel:FindFirstChild("Clerk")
	local head = clerkModel and clerkModel:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		promptHost = head
	end
	if promptHost then
		local hirePrompt = Instance.new("ProximityPrompt")
		hirePrompt.ActionText = "Устроиться"
		hirePrompt.ObjectText = "Администратор"
		hirePrompt.KeyboardKeyCode = Enum.KeyCode.E
		hirePrompt.HoldDuration = 0
		hirePrompt.MaxActivationDistance = 14
		hirePrompt.RequiresLineOfSight = false
		hirePrompt.Parent = promptHost
		hirePrompt.Triggered:Connect(function(player)
			if signing[player] then
				return
			end
			signing[player] = true
			hirePlayer(player)
			if signStart:IsA("RemoteEvent") then
				signStart:FireClient(player)
			end
			task.delay(5, function()
				signing[player] = nil
			end)
		end)
	end

	local depot = Config.Depot
	local bayX = depot.BuildingCenter.X + depot.BuildingSize.X / 2 + 0.85
	local bay = part(
		Vector3.new(3.4, 2.6, 0.25),
		CFrame.new(bayX, 3.2, depot.BuildingCenter.Z) * CFrame.Angles(0, math.rad(-90), 0),
		Color3.fromRGB(36, 40, 48)
	)
	bay.Name = "RepairBay"
	bay.CanCollide = false
	surfaceText(bay, "РЕМОНТ", Enum.NormalId.Front, Color3.fromRGB(240, 210, 120))
	surfaceText(bay, "РЕМОНТ", Enum.NormalId.Back, Color3.fromRGB(240, 210, 120))
	local repairPrompt = Instance.new("ProximityPrompt")
	repairPrompt.ActionText = "Починить · £" .. tostring(Config.Economy.Repair)
	repairPrompt.ObjectText = "Мастерская"
	repairPrompt.KeyboardKeyCode = Enum.KeyCode.E
	repairPrompt.HoldDuration = 0
	repairPrompt.MaxActivationDistance = 12
	repairPrompt.RequiresLineOfSight = false
	repairPrompt.Parent = bay
	repairPrompt.Triggered:Connect(function(player)
		local cab = owned[player]
		if not cab or not cab.Parent then
			return
		end
		local fee = Config.Economy.Repair
		if not Money.trySpend(player, fee) then
			return
		end
		if not Cab.repair(cab) then
			Money.add(player, fee)
			return
		end
		player:SetAttribute("CabDamage", 0)
	end)
end

return TaxiDepot
