-- Кэб: блочный чёрный кэб. Езда — аркадная, через LinearVelocity (плоскость)
-- и AngularVelocityConstraint по сигналам VehicleSeat Throttle/Steer.
-- Пустой кэб закреплён (не расходует физику и не может придавить игрока).

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Cab = {}

local BLACK = Color3.fromRGB(24, 24, 26)
local CREAM = Color3.fromRGB(228, 222, 205)
local GLASS = Color3.fromRGB(90, 110, 130)
local YELLOW = Color3.fromRGB(250, 200, 40)

-- Активные (занятые игроком) кэбы для общего цикла управления
local activeCabs: { { chassis: Part, seat: VehicleSeat, linVel: LinearVelocity, angVel: AngularVelocityConstraint } } =
	{}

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
	weldToChassis(newPart(Vector3.new(8.4, 1.2, 4.6), CFrame.new(), bodyColor), CFrame.new(0, 2.6, -5.6))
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
	local sideGlassL = newPart(Vector3.new(0.24, 2, 7), GLASS, Enum.Material.Glass)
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

	-- Фары
	local headL = newPart(Vector3.new(1.2, 0.6, 0.3), CFrame.new(), Color3.fromRGB(255, 240, 200), Enum.Material.Neon)
	weldToChassis(headL, CFrame.new(-2.8, 2.2, -8.5))
	local headR = headL:Clone()
	weldToChassis(headR, CFrame.new(2.8, 2.2, -8.5))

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

	local angVel = Instance.new("AngularVelocityConstraint")
	angVel.Attachment0 = attachment
	angVel.RelativeTo = Enum.ActuatorRelativeTo.World
	angVel.MaxTorque = 40000
	angVel.AngularVelocity = Vector3.zero
	angVel.Enabled = false
	angVel.Parent = chassis

	local entry: {
		chassis: Part,
		seat: VehicleSeat,
		linVel: LinearVelocity,
		angVel: AngularVelocityConstraint,
	} =
		{ chassis = chassis, seat = seat, linVel = linVel, angVel = angVel }

	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occupant = seat.Occupant
		if occupant then
			local player = Players:GetPlayerFromCharacter(occupant.Parent)
			if player then
				chassis.Anchored = false
				pcall(function()
					chassis:SetNetworkOwner(player)
				end)
				linVel.Enabled = true
				angVel.Enabled = true
				table.insert(activeCabs, entry)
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
		entry.linVel.PlaneVelocity = Vector2.new(flat.X * speed, flat.Z * speed)

		local fwdSpeed = chassis.AssemblyLinearVelocity:Dot(flat)
		local turnRate = math.rad(Config.Cab.TurnSpeed) * math.min(1, math.abs(fwdSpeed) / 14)
		if fwdSpeed < -0.5 then
			turnRate = -turnRate -- задний ход рулится наоборот
		end
		entry.angVel.AngularVelocity = Vector3.new(0, -steer * turnRate, 0)
	end
end)

return Cab
