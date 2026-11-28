-- Кэб: блочный чёрный кэб. Единственный цикл езды в игре: LinearVelocity
-- в плоскости XZ и AngularVelocity по Throttle/Steer сиденья.
-- Физику считает сервер. Пустой кэб закреплён.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Police = require(script.Parent:WaitForChild("Police"))

local Cab = {}

local BLACK = Color3.fromRGB(24, 24, 26)
local CREAM = Color3.fromRGB(228, 222, 205)
local GLASS = Color3.fromRGB(90, 110, 130)
local YELLOW = Color3.fromRGB(250, 200, 40)

-- Активные (занятые игроком) кэбы для общего цикла управления
type CabDrive = {
	chassis: Part,
	seat: VehicleSeat,
	linVel: LinearVelocity,
	angVel: AngularVelocity,
	maxSpeed: number,
	heads: { SpotLight },
	brakes: { PointLight },
	setDoor: (boolean) -> (),
	baseMax: number,
	hitAt: number,
	redAt: number,
	hood: Part,
	dent: Part,
	paint: Color3,
}
local activeCabs: { CabDrive } = {}
local built: { [Model]: CabDrive } = {}

local homes: { [Model]: CFrame } = {}

local function newPart(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

-- Создаёт кэб в точке groundPos (низ на земле), лицом вперёд по cf. Возвращает модель.
function Cab.build(
	groundCF: CFrame,
	variant: { Id: string, Name: string, Desc: string, Color: { number }, MaxSpeed: number }?
): Model
	local model = Instance.new("Model")
	model.Name = "BlackCab"
	CollectionService:AddTag(model, "BlackCab")

	local bodyColor = BLACK
	local maxSpeed = Config.Cab.MaxSpeed
	if variant then
		bodyColor = Color3.fromRGB(variant.Color[1], variant.Color[2], variant.Color[3])
		maxSpeed = variant.MaxSpeed
	end

	local chassis = newPart(Vector3.new(9, 1.6, 17), groundCF * CFrame.new(0, 1.9, 0), bodyColor)
	chassis.CustomPhysicalProperties = PhysicalProperties.new(3, 0.5, 0.3)
	chassis.Anchored = true -- закреплён, пока никто не сидит
	chassis.Parent = model
	model.PrimaryPart = chassis

	local function weldToChassis(p: Part, cf: CFrame)
		p.CFrame = groundCF * cf
		p.Parent = model
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = chassis
		weld.Part1 = p
		weld.Parent = p
	end

	-- Кузов: капот, кабина, багажник, бамперы
	local hood = newPart(Vector3.new(8.4, 1.2, 4.6), CFrame.new(), bodyColor)
	hood.Name = "Hood"
	weldToChassis(hood, CFrame.new(0, 2.6, -5.6))
	local dent = newPart(Vector3.new(2.4, 0.22, 1.5), CFrame.new(), Color3.fromRGB(48, 36, 30))
	dent.Name = "Dent"
	dent.CanCollide = false
	dent.Massless = true
	dent.Transparency = 1
	weldToChassis(dent, CFrame.new(0.6, 3.32, -7.1))
	model:SetAttribute("CabDamage", 0)
	weldToChassis(newPart(Vector3.new(8.4, 2.8, 7.6), CFrame.new(), bodyColor), CFrame.new(0, 3.9, 0.4))
	weldToChassis(newPart(Vector3.new(8.4, 1.4, 3.6), CFrame.new(), bodyColor), CFrame.new(0, 2.7, 6.2))
	weldToChassis(newPart(Vector3.new(8.8, 1, 0.8), CFrame.new(), CREAM), CFrame.new(0, 1.5, -8.4))
	weldToChassis(newPart(Vector3.new(8.8, 1, 0.8), CFrame.new(), CREAM), CFrame.new(0, 1.5, 8.4))

	-- Остекление кабины
	local function glass(cf: CFrame)
		local g = newPart(Vector3.new(7.6, 2, 0.24), cf, GLASS, Enum.Material.Glass)
		g.Transparency = 0.45
		weldToChassis(g, cf)
	end
	glass(CFrame.new(0, 4.1, -3.6))
	glass(CFrame.new(0, 4.1, 4.2))
	local sideGlassL = newPart(Vector3.new(0.24, 2, 7), CFrame.new(), GLASS, Enum.Material.Glass)
	sideGlassL.Transparency = 0.45
	weldToChassis(sideGlassL, CFrame.new(-4.25, 4.1, 0.4))
	local sideGlassR = sideGlassL:Clone()
	weldToChassis(sideGlassR, CFrame.new(4.25, 4.1, 0.4))

	-- Крыша и шашка TAXI (текст на самой шашке)
	weldToChassis(newPart(Vector3.new(8.6, 0.7, 8), CFrame.new(), bodyColor), CFrame.new(0, 5.55, 0.4))
	local sign = newPart(Vector3.new(3, 1, 1.4), CFrame.new(), YELLOW, Enum.Material.Neon)
	weldToChassis(sign, CFrame.new(0, 6.4, 0))

	local function taxiText(face: Enum.NormalId)
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 50
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = "TAXI"
		label.TextColor3 = Color3.fromRGB(30, 30, 30)
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.Parent = gui
		gui.Parent = sign
	end
	taxiText(Enum.NormalId.Front)
	taxiText(Enum.NormalId.Back)

	-- Фары и стопы. Свет включается, когда в кэбе есть водитель.
	local headL = newPart(Vector3.new(1.2, 0.6, 0.3), CFrame.new(), Color3.fromRGB(255, 240, 200), Enum.Material.Neon)
	weldToChassis(headL, CFrame.new(-2.8, 2.2, -8.5))
	local headR = headL:Clone()
	weldToChassis(headR, CFrame.new(2.8, 2.2, -8.5))
	local function lampOn(host: Part, angle: number)
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Front
		spot.Range = 48
		spot.Brightness = 3
		spot.Angle = angle
		spot.Color = Color3.fromRGB(255, 236, 200)
		spot.Enabled = false
		spot.Parent = host
		return spot
	end
	local headSpotL = lampOn(headL, 70)
	local headSpotR = lampOn(headR, 70)
	local brakeL = newPart(Vector3.new(1.3, 0.55, 0.25), CFrame.new(), Color3.fromRGB(140, 24, 24), Enum.Material.Neon)
	weldToChassis(brakeL, CFrame.new(-2.8, 2.3, 8.55))
	local brakeR = brakeL:Clone()
	weldToChassis(brakeR, CFrame.new(2.8, 2.3, 8.55))
	local brakeLightL = Instance.new("PointLight")
	brakeLightL.Range = 10
	brakeLightL.Brightness = 0
	brakeLightL.Color = Color3.fromRGB(255, 40, 40)
	brakeLightL.Parent = brakeL
	local brakeLightR = brakeLightL:Clone()
	brakeLightR.Parent = brakeR

	-- Дверь водителя. Открыта, пока место пустое, и едет вместе с кузовом.
	local door = newPart(Vector3.new(0.18, 2.5, 3.1), CFrame.new(), bodyColor)
	door.Name = "CabDoor"
	door.CanCollide = false
	door.Massless = true
	door.Parent = model
	local doorMotor = Instance.new("Motor6D")
	doorMotor.Name = "DoorHinge"
	doorMotor.Part0 = chassis
	doorMotor.Part1 = door
	doorMotor.C0 = CFrame.new(-4.35, 1.4, -0.4)
	doorMotor.C1 = CFrame.new(0, 0, -1.4)
	doorMotor.Parent = chassis
	local function setDoor(open: boolean)
		local swing = if open then CFrame.Angles(0, math.rad(-72), 0) else CFrame.identity
		doorMotor.C0 = CFrame.new(-4.35, 1.4, -0.4) * swing
	end
	setDoor(true)

	-- Колёса (декоративные, без коллизий)
	for _, w in { { -4.2, -5.6 }, { 4.2, -5.6 }, { -4.2, 5.6 }, { 4.2, 5.6 } } do
		local cf = groundCF * CFrame.new(w[1], 1.2, w[2]) * CFrame.Angles(0, 0, math.rad(90))
		local wheel = newPart(Vector3.new(0.8, 2.3, 2.3), cf, Color3.fromRGB(25, 25, 27))
		wheel.CanCollide = false
		wheel.Parent = model
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = chassis
		weld.Part1 = wheel
		weld.Parent = wheel
	end

	-- Сиденье водителя (слева, как в Великобритании)
	local seat = Instance.new("VehicleSeat")
	seat.Size = Vector3.new(2.6, 0.6, 2.6)
	seat.CFrame = groundCF * CFrame.new(-1.6, 3.1, -1.6)
	seat.Color = Color3.fromRGB(60, 60, 64)
	seat.Material = Enum.Material.Fabric
	seat.MaxSpeed = 0 -- ездим своими констрейнтами, штатный мотор выключен
	seat.Torque = 0
	seat.TurnSpeed = 0
	seat.HeadsUpDisplay = false
	seat.Parent = model
	local seatWeld = Instance.new("WeldConstraint")
	seatWeld.Part0 = chassis
	seatWeld.Part1 = seat
	seatWeld.Parent = seat

	-- Аркадный драйвер: движение в плоскости XZ + поворот вокруг Y
	local attachment = Instance.new("Attachment")
	attachment.Parent = chassis

	local linVel = Instance.new("LinearVelocity")
	linVel.Attachment0 = attachment
	linVel.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	linVel.RelativeTo = Enum.ActuatorRelativeTo.World
	linVel.PrimaryTangentAxis = Enum.NormalId.X
	linVel.SecondaryTangentAxis = Enum.NormalId.Z
	linVel.MaxForce = 60000
	linVel.PlaneVelocity = Vector2.zero
	linVel.Enabled = false
	linVel.Parent = chassis

	local angVel = Instance.new("AngularVelocity")
	angVel.Attachment0 = attachment
	angVel.RelativeTo = Enum.ActuatorRelativeTo.World
	angVel.MaxTorque = 40000
	angVel.AngularVelocity = Vector3.zero
	angVel.Enabled = false
	angVel.Parent = chassis

	local entry: CabDrive =
		{
			chassis = chassis,
			seat = seat,
			linVel = linVel,
			angVel = angVel,
			maxSpeed = maxSpeed,
			heads = { headSpotL, headSpotR },
			brakes = { brakeLightL, brakeLightR },
			setDoor = setDoor,
			baseMax = maxSpeed,
			hitAt = 0,
			redAt = 0,
			hood = hood,
			dent = dent,
			paint = bodyColor,
		}

	homes[model] = chassis.CFrame
	built[model] = entry
	model.Destroying:Connect(function()
		homes[model] = nil
		built[model] = nil
	end)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Сесть за руль"
	prompt.ObjectText = "Кэб"
	prompt.HoldDuration = 0.15
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = chassis
	prompt.Triggered:Connect(function(player)
		local ownerId = model:GetAttribute("OwnerUserId")
		if typeof(ownerId) ~= "number" or player.UserId ~= ownerId then
			return
		end
		if seat.Occupant then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not humanoid or humanoid.Health <= 0 then
			return
		end
		character:PivotTo(seat.CFrame * CFrame.new(0, 3, 0))
		humanoid.Sit = true
		seat:Sit(humanoid)
	end)

	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occupant = seat.Occupant
		prompt.Enabled = occupant == nil
		entry.setDoor(occupant == nil)
		for _, spot in entry.heads do
			spot.Enabled = occupant ~= nil
		end
		if occupant then
			local player = Players:GetPlayerFromCharacter(occupant.Parent)
			if player then
				local ownerId = model:GetAttribute("OwnerUserId")
				if typeof(ownerId) ~= "number" or player.UserId ~= ownerId then
					occupant.Sit = false
					return
				end
				chassis.Anchored = false
				-- nil оставляет расчёт на сервере: скорости пишет Heartbeat ниже
				pcall(function()
					chassis:SetNetworkOwner(nil)
				end)
				linVel.Enabled = true
				angVel.Enabled = true
				if not table.find(activeCabs, entry) then
					table.insert(activeCabs, entry)
				end
			end
		else
			linVel.Enabled = false
			angVel.Enabled = false
			local index = table.find(activeCabs, entry)
			if index then
				table.remove(activeCabs, index)
			end
			chassis.AssemblyLinearVelocity = Vector3.zero
			chassis.AssemblyAngularVelocity = Vector3.zero
			for _, light in entry.brakes do
				light.Brightness = 0
			end
			-- дам машине осесть и закреплю, чтобы пустые кэбы не расходовали физику
			task.delay(1, function()
				if not seat.Occupant and not chassis.Anchored then
					chassis.Anchored = true
				end
			end)
		end
	end)

	model.Parent = workspace
	return model
end

function Cab.getSeat(model: Model): VehicleSeat?
	return model:FindFirstChildOfClass("VehicleSeat")
end

function Cab.repair(model: Model): boolean
	local entry = built[model]
	if not entry then
		return false
	end
	model:SetAttribute("CabDamage", 0)
	entry.dent.Transparency = 1
	entry.hood.Color = entry.paint
	entry.maxSpeed = entry.baseMax
	return true
end

function Cab.flatSpeed(model: Model): number
	local chassis = model.PrimaryPart
	if not chassis or not chassis:IsA("BasePart") then
		return 0
	end
	local velocity = chassis.AssemblyLinearVelocity
	return Vector3.new(velocity.X, 0, velocity.Z).Magnitude
end

-- Ставит кэб на место сборки и закрепляет. Сиденье отпускает.
function Cab.park(model: Model)
	local home = homes[model]
	local chassis = model.PrimaryPart
	if not home or not chassis or not chassis:IsA("BasePart") then
		return
	end
	local seat = Cab.getSeat(model)
	local linVel = chassis:FindFirstChildOfClass("LinearVelocity")
	local angVel = chassis:FindFirstChildOfClass("AngularVelocity")
	if linVel then
		linVel.Enabled = false
		linVel.PlaneVelocity = Vector2.zero
	end
	if angVel then
		angVel.Enabled = false
		angVel.AngularVelocity = Vector3.zero
	end
	if seat and seat.Occupant then
		seat.Occupant.Sit = false
	end
	chassis.AssemblyLinearVelocity = Vector3.zero
	chassis.AssemblyAngularVelocity = Vector3.zero
	chassis.Anchored = true
	model:PivotTo(home)
end

local function signalAhead(origin: Vector3, flatLook: Vector3): (string?, number)
	local bestState: string? = nil
	local bestDist = 26
	for _, signal in CollectionService:GetTagged("TrafficSignal") do
		if signal:IsA("BasePart") then
			local rel = Vector3.new(signal.Position.X - origin.X, 0, signal.Position.Z - origin.Z)
			local dist = rel.Magnitude
			if dist < bestDist and dist > 8 then
				local toSignal = rel.Unit
				if toSignal:Dot(flatLook) > 0.62 then
					local face = signal.CFrame.LookVector
					local faceFlat = Vector3.new(face.X, 0, face.Z)
					if faceFlat.Magnitude > 0.1 and faceFlat.Unit:Dot(-flatLook) > 0.5 then
						local state = signal:GetAttribute("Signal")
						if typeof(state) == "string" then
							bestState = state
							bestDist = dist
						end
					end
				end
			end
		end
	end
	return bestState, bestDist
end

local function occupantCharacter(seat: VehicleSeat): Model?
	local humanoid = seat.Occupant
	return humanoid and humanoid.Parent or nil
end

-- Единый цикл управления (только занятые кэбы)
RunService.Heartbeat:Connect(function()
	for _, entry in activeCabs do
		local chassis, seat = entry.chassis, entry.seat
		local throttle = seat.Throttle
		local steer = seat.Steer

		local fwd = chassis.CFrame.LookVector
		local flat = Vector3.new(fwd.X, 0, fwd.Z)
		if flat.Magnitude < 0.01 then
			continue
		end
		flat = flat.Unit

		local speed = throttle * entry.maxSpeed
		if throttle > 0 then
			local state, dist = signalAhead(chassis.Position, flat)
			local movingNow = Vector3.new(chassis.AssemblyLinearVelocity.X, 0, chassis.AssemblyLinearVelocity.Z).Magnitude
			if state == "Red" and dist > 8 and dist < 16 and movingNow > 10 and os.clock() - entry.redAt > 3 then
				entry.redAt = os.clock()
				local driver = Players:GetPlayerFromCharacter(seat.Occupant and seat.Occupant.Parent or nil)
				if driver then
					Police.star(driver)
				end
			end
		end
		entry.linVel.PlaneVelocity = Vector2.new(flat.X * speed, flat.Z * speed)

		local fwdSpeed = chassis.AssemblyLinearVelocity:Dot(flat)
		local turnRate = math.rad(Config.Cab.TurnSpeed) * math.min(1, math.abs(fwdSpeed) / 14)
		if fwdSpeed < -0.5 then
			turnRate = -turnRate -- задний ход рулится наоборот
		end
		entry.angVel.AngularVelocity = Vector3.new(0, -steer * turnRate, 0)
		local braking = throttle < -0.05
		for _, light in entry.brakes do
			light.Brightness = if braking then 4 else 0.4
		end
		if Cab.flatSpeed(chassis.Parent :: Model) > 14 then
			local params = OverlapParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { chassis.Parent :: Instance }
			local hits = workspace:GetPartBoundsInRadius(chassis.Position + flat * 6, 6, params)
			local driver = occupantCharacter(seat)
			for _, hit in hits do
				local model = hit:FindFirstAncestorOfClass("Model")
				local humanoid = model and model:FindFirstChildOfClass("Humanoid")
				local carried = model and model:FindFirstChild("HumanoidRootPart")
				local fare = carried and carried:FindFirstChild("PassengerWeld")
				if humanoid and model ~= driver and not fare then
					local player = Players:GetPlayerFromCharacter(seat.Occupant and seat.Occupant.Parent or nil)
					if player then
						Police.star(player)
					end
					break
				end
			end
		end
		local moving = Cab.flatSpeed(chassis.Parent :: Model)
		if moving > 20 and os.clock() - entry.hitAt > 0.85 then
			local params = OverlapParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { chassis.Parent :: Instance }
			local hits = workspace:GetPartBoundsInBox(chassis.CFrame * CFrame.new(0, 0.2, -10.2), Vector3.new(6.5, 2.2, 2.4), params)
			for _, hit in hits do
				if hit.CanCollide and not CollectionService:HasTag(hit, "TrafficSignal") then
					entry.hitAt = os.clock()
					local cabModel = chassis.Parent
					local current = if cabModel then cabModel:GetAttribute("CabDamage") else 0
					local damage = math.clamp((if typeof(current) == "number" then current else 0) + math.clamp(moving / 6, 8, 24), 0, 100)
					if cabModel then
						cabModel:SetAttribute("CabDamage", damage)
					end
					entry.dent.Transparency = 0
					entry.hood.Color = entry.paint:Lerp(Color3.fromRGB(72, 54, 44), damage / 100)
					entry.maxSpeed = entry.baseMax * (1 - 0.4 * damage / 100)
					local player = Players:GetPlayerFromCharacter(seat.Occupant and seat.Occupant.Parent or nil)
					if player then
						player:SetAttribute("CabDamage", damage)
					end
					break
				end
			end
		end
	end
end)

return Cab
