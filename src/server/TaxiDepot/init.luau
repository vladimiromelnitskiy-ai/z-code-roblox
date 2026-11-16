-- Таксопарк: здание с интерьером и стойкой регистрации, парковка кэбов,
-- найм через ProximityPrompt, катсцена (клиент) и телепорт в кэб.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Cab = require(script.Parent:WaitForChild("Cab"))
local NPC = require(script.Parent:WaitForChild("NPC"))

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
	local floorTop = 0.4

	-- Пол и крыша
	box(cx, floorTop - 0.2, cz, w, 0.4, d, FLOOR, Enum.Material.Concrete)
	box(cx, floorTop + h + 0.5, cz, w + 1, 1, d + 1, WALL_DARK, Enum.Material.Concrete)

	-- Северная стена (глухая, с окном)
	box(cx, floorTop + h / 2, cz - d / 2, w, h, 1, WALL, Enum.Material.Brick)
	local backWin = box(
		cx,
		floorTop + h * 0.62,
		cz - d / 2 - 0.1,
		w * 0.6,
		h * 0.3,
		0.3,
		Color3.fromRGB(90, 110, 130),
		Enum.Material.Glass
	)
	backWin.Transparency = 0.5

	-- Боковые стены
	box(cx - w / 2, floorTop + h / 2, cz, 1, h, d, WALL, Enum.Material.Brick)
	box(cx + w / 2, floorTop + h / 2, cz, 1, h, d, WALL, Enum.Material.Brick)

	-- Южная стена с входом (дверной проём по центру)
	local side = (w - D.DoorGap) / 2
	box(cx - (D.DoorGap / 2 + side / 2), floorTop + h / 2, cz + d / 2, side, h, 1, WALL, Enum.Material.Brick)
	box(cx + (D.DoorGap / 2 + side / 2), floorTop + h / 2, cz + d / 2, side, h, 1, WALL, Enum.Material.Brick)
	box(cx, floorTop + h - 1.4, cz + d / 2, D.DoorGap, 2.8, 1, WALL, Enum.Material.Brick)
	-- окна по бокам двери
	for _, sideX in { cx - side / 2 - 2, cx + side / 2 + 2 } do
		local win = box(
			sideX,
			floorTop + h * 0.55,
			cz + d / 2 + 0.1,
			4,
			3,
			0.3,
			Color3.fromRGB(90, 110, 130),
			Enum.Material.Glass
		)
		win.Transparency = 0.5
	end

	-- Вывеска над входом (текст на самой вывеске; она же — уличная точка найма)
	local sign = box(
		cx,
		floorTop + h + 1.6,
		cz + d / 2 + 0.6,
		10,
		1.8,
		0.4,
		Color3.fromRGB(24, 24, 26),
		Enum.Material.SmoothPlastic
	)
	entranceSignPart = sign
	surfaceText(sign, "TAXI COMPANY", Enum.NormalId.Front, Color3.fromRGB(250, 200, 40))
	surfaceText(sign, "TAXI COMPANY", Enum.NormalId.Back, Color3.fromRGB(250, 200, 40))

	-- Постер внутри: наём водителей
	local poster = box(cx - 10, floorTop + 5, cz - d / 2 + 0.65, 5, 3.4, 0.15, Color3.fromRGB(240, 234, 220))
	surfaceText(
		poster,
		"ТРЕБУЮТСЯ ВОДИТЕЛИ КЭБОВ",
		Enum.NormalId.Back,
		Color3.fromRGB(40, 40, 44)
	)

	-- Интерьер: свет
	for _, lx in { cx - 10, cx + 10 } do
		local lamp = box(lx, floorTop + h - 1, cz, 3, 0.4, 1.2, Color3.fromRGB(255, 240, 200), Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Range = 26
		light.Brightness = 1.4
		light.Color = Color3.fromRGB(255, 245, 220)
		light.Parent = lamp
	end

	-- Стойка регистрации
	local dx, dz = D.Desk.X, D.Desk.Z
	box(dx, floorTop + 1.7, dz, 9, 3.4, 2, Color3.fromRGB(96, 74, 52), Enum.Material.Wood)
	deskTopPart = box(dx, floorTop + 3.5, dz, 9.8, 0.3, 2.8, Color3.fromRGB(60, 46, 34), Enum.Material.Wood)
	-- компьютер на стойке
	box(dx + 2.6, floorTop + 4.3, dz, 2.2, 1.4, 0.3, Color3.fromRGB(30, 30, 34), Enum.Material.SmoothPlastic)
	-- табличка стойки (текст на табличке)
	local deskSign =
		box(dx, floorTop + 4.1, dz + 1.45, 4, 0.9, 0.15, Color3.fromRGB(24, 24, 26), Enum.Material.SmoothPlastic)
	surfaceText(deskSign, "РЕГИСТРАЦИЯ", Enum.NormalId.Front)

	-- Стулья для ожидающих
	for _, offset in { { -8, 6 }, { -5, 6 }, { 8, 6 } } do
		local bx, bz = cx + offset[1], cz + offset[2]
		box(bx, floorTop + 1.1, bz, 3, 0.4, 3, Color3.fromRGB(70, 70, 78), Enum.Material.Fabric)
		box(bx, floorTop + 2.2, bz + 1.2, 3, 2.4, 0.5, Color3.fromRGB(70, 70, 78), Enum.Material.Fabric)
	end

	-- Растение у стены
	pole(cx - 13, floorTop + 1.4, cz - 8, 2.8, 2, Color3.fromRGB(150, 120, 80), Enum.Material.Concrete)
	local leafBall = part(
		Vector3.new(3, 3, 3),
		CFrame.new(cx - 13, floorTop + 4.2, cz - 8),
		Color3.fromRGB(70, 130, 60),
		Enum.Material.Grass
	)
	leafBall.Shape = Enum.PartType.Ball

	-- Администратор за стойкой: живой R15-персонаж в белой рубашке
	local clerk, clerkHumanoid = NPC.makeHuman(
		Vector3.new(D.Clerk.X, floorTop, D.Clerk.Z),
		math.pi, -- лицом к входу (юг)
		nil,
		Color3.fromRGB(255, 220, 185),
		Color3.fromRGB(240, 240, 235),
		Color3.fromRGB(45, 45, 55)
	)
	clerk.Name = "Clerk"
	NPC.playIdle(clerkHumanoid)
	local clerkRoot = clerk:FindFirstChild("HumanoidRootPart")
	if clerkRoot and clerkRoot:IsA("BasePart") then
		clerkRoot.Anchored = true -- стоит за стойкой стабильно
		clerkPart = clerkRoot
	end
end

local function buildParking()
	local P = Config.Depot.Parking
	local asphalt = Color3.fromRGB(52, 52, 56)

	box(P.Center.X, 0.15, P.Center.Z, P.Size.X, 0.3, P.Size.Y, asphalt, Enum.Material.Asphalt)

	-- Разметка мест
	for _, spotX in P.SpotX do
		for _, lineOffset in { -7.5, 7.5 } do
			local line = box(
				spotX + lineOffset,
				0.32,
				P.SpotZ,
				0.4,
				0.06,
				18,
				Color3.fromRGB(235, 235, 225),
				Enum.Material.SmoothPlastic
			)
			line.CanCollide = false
		end
	end

	-- Ворота-арка на въезде со стороны дороги
	local gateZ = P.SpotZ + 15.5
	for _, gx in { P.Center.X - 26, P.Center.X + 26 } do
		part(Vector3.new(2.4, 9, 2.4), CFrame.new(gx, 4.9, gateZ), Color3.fromRGB(150, 78, 58), Enum.Material.Brick)
		ball(gx, 9.8, gateZ, 2, Color3.fromRGB(196, 40, 40), Enum.Material.SmoothPlastic)
	end
	local beam = part(
		Vector3.new(56, 2.2, 2),
		CFrame.new(P.Center.X, 10.4, gateZ),
		Color3.fromRGB(24, 24, 26),
		Enum.Material.SmoothPlastic
	)
	surfaceText(beam, "TAXI COMPANY · въезд", Enum.NormalId.Front, Color3.fromRGB(250, 200, 40))
	surfaceText(beam, "TAXI COMPANY · въезд", Enum.NormalId.Back, Color3.fromRGB(250, 200, 40))

	-- Зона выдачи автомобилей у первого места
	local issuePlate = part(
		Vector3.new(14, 0.08, 10),
		CFrame.new(P.SpotX[1] + 2, 0.42, P.SpotZ - 12),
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
		local cab = Cab.build(CFrame.new(spotX, 0.32, P.SpotZ), variant)
		cab:SetAttribute("Variant", variant.Id)
		table.insert(parkedCabs, cab)
	end
end

local function hireIntoVariant(player: Player, variantId: string)
	local variant
	for _, v in Config.Cab.Variants do
		if v.Id == variantId then
			variant = v
			break
		end
	end
	if not variant then
		return
	end

	-- Витринный кэб варианта, если свободен; иначе спавним новый
	local target: Model? = nil
	for _, cab in parkedCabs do
		local tag = cab:GetAttribute("Variant")
		local seat = Cab.getSeat(cab)
		if tag == variant.Id and seat and not seat.Occupant then
			target = cab
			break
		end
	end
	if not target then
		local P = Config.Depot.Parking
		target = Cab.build(CFrame.new(P.SpotX[#P.SpotX] + 15, 0.32, P.SpotZ), variant)
		target:SetAttribute("Variant", variant.Id)
		table.insert(parkedCabs, target)
	end

	local seat = Cab.getSeat(target)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not seat or not humanoid or humanoid.Health <= 0 then
		return
	end
	if seat.Occupant and seat.Occupant.Parent ~= character then
		return
	end
	character:PivotTo(seat.CFrame * CFrame.new(0, 3, 0))
	humanoid.Sit = true
	seat:Sit(humanoid)

	local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
	local hired = remotesFolder and remotesFolder:FindFirstChild("Hired")
	if hired and hired:IsA("RemoteEvent") then
		hired:FireClient(player)
	end
end

function TaxiDepot.Start()
	if depotModel then
		return
	end

	depotModel = Instance.new("Model")
	depotModel.Name = "TaxiDepot"
	depotModel.Parent = workspace

	buildBuilding()
	buildParking()

	-- Меню найма: автоматически открывается у стойки, выбор машины — на клиенте
	local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
	local menuRemote = remotesFolder:WaitForChild("DepotMenu")
	local choiceRemote = remotesFolder:WaitForChild("HireChoice")

	choiceRemote.OnServerEvent:Connect(function(player, variantId)
		if typeof(variantId) ~= "string" then
			return
		end
		local ok, err = pcall(hireIntoVariant, player, variantId)
		if not ok then
			warn("[TaxiDepot] hire error: " .. tostring(err))
		end
	end)

	-- === Катсцена найма: игрок подходит к стойке, работодатель оживает ===
	local cutsceneStartRemote = remotesFolder:WaitForChild("CutsceneStart")
	local cutsceneDoneRemote = remotesFolder:WaitForChild("CutsceneDone")
	local inCutscene: { [Player]: boolean } = {}
	local clerkFocus: Player? = nil

	local clerkModel = clerkPart and clerkPart.Parent
	local clerkNeck = clerkModel and clerkModel:FindFirstChild("Neck", true)
	local clerkShoulder = clerkModel and clerkModel:FindFirstChild("RightShoulder", true)
	if clerkNeck and not clerkNeck:IsA("Motor6D") then
		clerkNeck = nil
	end
	if clerkShoulder and not clerkShoulder:IsA("Motor6D") then
		clerkShoulder = nil
	end

	local baseClerkCF = clerkModel and clerkModel:GetPivot()

	local function restoreClerk()
		clerkFocus = nil
		if clerkModel and baseClerkCF then
			clerkModel:PivotTo(baseClerkCF)
		end
		if clerkNeck then
			clerkNeck.DesiredAngle = 0
		end
		if clerkShoulder then
			clerkShoulder.DesiredAngle = 0
		end
	end

	cutsceneStartRemote.OnServerEvent:Connect(function(player)
		if inCutscene[player] then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not humanoid or humanoid.Health <= 0 then
			return
		end

		inCutscene[player] = true
		clerkFocus = player

		-- Плавно подводим игрока к стойке (без телепортов)
		local sp = Config.Cutscene.StandPoint
		humanoid:MoveTo(Vector3.new(sp.X, sp.Y, sp.Z), 5)
		humanoid.MoveToFinished:Wait()
		local oldWalk = humanoid.WalkSpeed
		humanoid.WalkSpeed = 0

		-- Работодатель следит за игроком и жестикулирует
		task.spawn(function()
			local t0 = os.clock()
			while clerkFocus == player and inCutscene[player] do
				local targetChar = player.Character
				local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
				local clerkRoot = clerkPart
				if targetRoot and targetRoot:IsA("BasePart") and clerkRoot then
					local delta = targetRoot.Position - clerkRoot.Position
					local flat = Vector3.new(delta.X, 0, delta.Z)
					if flat.Magnitude > 1 then
						local yaw = math.atan2(-flat.X, -flat.Z)
						if clerkModel then
							local current = clerkModel:GetPivot()
							local curYaw = math.atan2(-current.LookVector.X, -current.LookVector.Z)
							local diff = math.atan2(math.sin(yaw - curYaw), math.cos(yaw - curYaw))
							local newYaw = curYaw + diff * 0.25
							clerkModel:PivotTo(CFrame.new(current.Position) * CFrame.Angles(0, newYaw, 0))
						end
						if clerkNeck then
							local pitch = math.atan2(delta.Y, flat.Magnitude)
							clerkNeck.DesiredAngle = math.clamp(-pitch, -0.5, 0.5)
						end
					end
					if clerkShoulder then
						clerkShoulder.DesiredAngle = math.sin((os.clock() - t0) * 3.2) * 0.35
					end
				end
				task.wait(0.3)
			end
		end)

		-- Клиент запускает камеру и субтитры
		menuRemote:FireClient(player, true, "cutscene")

		-- Страховка: если клиент молчит, вернём управление через 25 секунд
		task.delay(25, function()
			if inCutscene[player] then
				inCutscene[player] = nil
				restoreClerk()
				local char = player.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if hum then
					hum.WalkSpeed = 16
				end
				menuRemote:FireClient(player, true, "cars")
			end
		end)

		local conn
		conn = cutsceneDoneRemote.OnServerEvent:Connect(function(p)
			if p ~= player then
				return
			end
			conn:Disconnect()
			if not inCutscene[player] then
				return
			end
			inCutscene[player] = nil
			restoreClerk()
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.WalkSpeed = 16
			end
			menuRemote:FireClient(player, true, "cars")
		end)
	end)

	local openFor: { [Player]: boolean } = {}
	task.spawn(function()
		while true do
			task.wait(0.4)
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local inRange = false
				if root and root:IsA("BasePart") then
					-- от центра здания депо: вход, стойка и край парковки
					local d = (root.Position - Vector3.new(
						Config.Depot.BuildingCenter.X,
						root.Position.Y,
						Config.Depot.BuildingCenter.Z
					)).Magnitude
					inRange = d < 40
				end
				if inRange and not openFor[player] then
					openFor[player] = true
					menuRemote:FireClient(player, true)
				elseif not inRange and openFor[player] then
					openFor[player] = nil
					menuRemote:FireClient(player, false)
				end
			end
		end
	end)
end

return TaxiDepot
