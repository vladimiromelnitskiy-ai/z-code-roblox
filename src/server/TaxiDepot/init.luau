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
	local floorTop = 0.4

	-- Современное здание: светлые панели, витражи, плоская крыша
	local PANEL = Color3.fromRGB(205, 205, 208)
	local PANEL_DARK = Color3.fromRGB(90, 94, 100)
	local GLASS = Color3.fromRGB(110, 140, 160)

	box(cx, floorTop - 0.2, cz, w, 0.4, d, Color3.fromRGB(120, 120, 124), Enum.Material.Concrete)
	box(cx, floorTop + h + 0.5, cz, w + 1.6, 0.8, d + 1.6, PANEL_DARK, Enum.Material.SmoothPlastic)
	box(cx - w / 2 - 0.5, floorTop + h + 1.1, cz, 1, 0.8, d + 1.6, PANEL, Enum.Material.Metal)
	box(cx + w / 2 + 0.5, floorTop + h + 1.1, cz, 1, 0.8, d + 1.6, PANEL, Enum.Material.Metal)

	box(cx, floorTop + h / 2, cz - d / 2, w, h, 1, PANEL, Enum.Material.Metal)
	box(cx - w / 2, floorTop + h / 2, cz, 1, h, d, PANEL, Enum.Material.Metal)
	box(cx + w / 2, floorTop + h / 2, cz, 1, h, d, PANEL, Enum.Material.Metal)

	-- Витраж фасада со стойками
	local side = (w - D.DoorGap) / 2
	for _, sx in { -1, 1 } do
		local segCX = cx + sx * (D.DoorGap / 2 + side / 2)
		box(segCX, floorTop + 1, cz + d / 2, side, 2, 0.6, PANEL_DARK, Enum.Material.Metal)
		local glass = box(segCX, floorTop + h / 2 + 0.5, cz + d / 2, side, h - 2, 0.25, GLASS, Enum.Material.Glass)
		glass.Transparency = 0.42
		for i = 1, 3 do
			box(
				segCX - side / 2 + i * side / 4,
				floorTop + h / 2 + 0.5,
				cz + d / 2 + 0.2,
				0.35,
				h - 2,
				0.3,
				PANEL_DARK,
				Enum.Material.Metal
			)
		end
	end
	box(cx, floorTop + h - 1.2, cz + d / 2, D.DoorGap, 2.4, 0.8, PANEL_DARK, Enum.Material.Metal)
	local doorGlass = box(cx, floorTop + 3, cz + d / 2, D.DoorGap - 0.8, 5.2, 0.24, GLASS, Enum.Material.Glass)
	doorGlass.Transparency = 0.4
	box(cx, floorTop + 3, cz + d / 2 + 0.2, 0.3, 5.2, 0.35, PANEL_DARK, Enum.Material.Metal)

	-- Козырёк над входом со светящимся лайтбоксом
	box(cx, floorTop + 6.4, cz + d / 2 + 3, w * 0.72, 0.5, 6.5, PANEL_DARK, Enum.Material.Metal)
	for _, px in { cx - w * 0.3, cx + w * 0.3 } do
		pole(px, 3.2, cz + d / 2 + 5.6, 6, 0.5, PANEL_DARK, Enum.Material.Metal)
	end
	local lightbox = box(cx, floorTop + 5.5, cz + d / 2 + 3.4, 12, 1.4, 0.5, Color3.fromRGB(24, 24, 26))
	surfaceText(lightbox, "TAXI COMPANY", Enum.NormalId.Front, Color3.fromRGB(250, 200, 60))
	surfaceText(lightbox, "TAXI COMPANY", Enum.NormalId.Back, Color3.fromRGB(250, 200, 60))

	-- Крышная вывеска на раме
	pole(cx - 8, floorTop + h + 2.6, cz, 3, 0.4, PANEL_DARK, Enum.Material.Metal)
	pole(cx + 8, floorTop + h + 2.6, cz, 3, 0.4, PANEL_DARK, Enum.Material.Metal)
	local roofSign = box(cx, floorTop + h + 3.6, cz, 18, 2.4, 0.4, Color3.fromRGB(24, 24, 26))
	surfaceText(roofSign, "TAXI COMPANY", Enum.NormalId.Front, Color3.fromRGB(250, 200, 60))
	surfaceText(roofSign, "TAXI.COM", Enum.NormalId.Back, Color3.fromRGB(250, 200, 60))

	-- Интерьер: LED-линии потолка
	for _, lx in { cx - 9, cx, cx + 9 } do
		local led = box(lx, floorTop + h - 0.7, cz, 10, 0.25, 0.5, Color3.fromRGB(255, 250, 235), Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Range = 24
		light.Brightness = 1.3
		light.Color = Color3.fromRGB(255, 248, 232)
		light.Parent = led
	end

	-- Лого-стена за администратором
	local logoWall = box(cx, floorTop + 5, cz - d / 2 + 0.7, 12, 6, 0.3, Color3.fromRGB(24, 24, 26))
	surfaceText(logoWall, "TAXI COMPANY", Enum.NormalId.Back, Color3.fromRGB(250, 200, 60))

	-- Современная стойка: мраморный топ, тёмный фронт
	local dx, dz = D.Desk.X, D.Desk.Z
	deskTopPart = box(dx, floorTop + 3.5, dz, 9.8, 0.3, 2.8, Color3.fromRGB(235, 235, 238), Enum.Material.Marble)
	box(dx, floorTop + 1.7, dz, 9, 3.4, 2, Color3.fromRGB(35, 38, 44), Enum.Material.SmoothPlastic)
	local deskSign = box(dx, floorTop + 4.1, dz + 1.45, 4, 0.9, 0.15, Color3.fromRGB(35, 38, 44))
	surfaceText(deskSign, "РЕГИСТРАЦИЯ", Enum.NormalId.Front, Color3.fromRGB(250, 200, 60))
	box(dx + 2.6, floorTop + 4.3, dz, 2.2, 1.4, 0.25, Color3.fromRGB(25, 25, 30))

	-- Зона ожидания: современные диваны
	for _, offset in { { -8, 5.5 }, { 8, 5.5 } } do
		local bx, bz = cx + offset[1], cz + offset[2]
		box(bx, floorTop + 1, bz, 5.5, 0.5, 2.2, Color3.fromRGB(70, 90, 120), Enum.Material.Fabric)
		box(bx, floorTop + 2.1, bz + 0.9, 5.5, 1.6, 0.4, Color3.fromRGB(70, 90, 120), Enum.Material.Fabric)
		box(bx, floorTop + 0.5, bz - 0.9, 5.5, 1, 0.3, Color3.fromRGB(50, 52, 58), Enum.Material.Metal)
	end

	-- Растения в кадках
	for _, px in { cx - 12, cx + 12 } do
		pole(px, floorTop + 1.2, cz - 6, 2.4, 2, Color3.fromRGB(60, 62, 66), Enum.Material.Metal)
		ball(px, floorTop + 3.6, cz - 6, 2.6, Color3.fromRGB(70, 125, 60), Enum.Material.Grass)
	end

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
					-- строго в 3 метрах от стойки регистрации
					local d = (root.Position - Vector3.new(Config.Depot.Desk.X, root.Position.Y, Config.Depot.Desk.Z)).Magnitude
					inRange = d < 3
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
