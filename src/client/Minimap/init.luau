-- Карта севером вверх. Не смотрит на камеру и не крутится вместе с героем.
-- Улицы ставятся один раз по координатам асфальта, каждый кадр сдвигается только рамка.
-- Стрелка в центре показывает, куда смотрит персонаж.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Chrome = require(script.Parent:WaitForChild("Chrome"))

local Minimap = {}

-- 95 пикселей радиуса / 220 стадов: на круге два квартала, улица читается полосой.
local SCALE = 95 / 220
local RIM = 82
local ROAD_COLOR = Color3.fromRGB(186, 182, 172)

function Minimap.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "Minimap"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 20
	gui.Parent = playerGui
	Chrome.bindMinimap(gui)

	local clip = Instance.new("Frame")
	clip.Name = "Clip"
	clip.Size = UDim2.fromOffset(190, 190)
	clip.Position = UDim2.new(0, 18, 1, -18)
	clip.AnchorPoint = Vector2.new(0, 1)
	clip.BackgroundColor3 = Color3.fromRGB(22, 26, 32)
	clip.ClipsDescendants = true
	clip.Parent = gui
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = clip
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(232, 196, 120)
	stroke.Thickness = 2
	stroke.Parent = clip

	local map = Instance.new("Frame")
	map.Name = "Map"
	map.Size = UDim2.fromScale(1, 1)
	map.AnchorPoint = Vector2.new(0.5, 0.5)
	map.Position = UDim2.fromScale(0.5, 0.5)
	map.BackgroundTransparency = 1
	map.Parent = clip

	local function hideOldRadar()
		local hud = playerGui:FindFirstChild("GTA6HUD")
		if not hud then
			return
		end
		for _, child in hud:GetChildren() do
			if child:IsA("GuiObject")
				and child.AnchorPoint == Vector2.new(0, 1)
				and child.Size.X.Offset == 200
				and child.Size.Y.Offset == 200
			then
				child.Visible = false
			end
		end
	end
	hideOldRadar()
	playerGui.ChildAdded:Connect(function(child)
		if child.Name == "GTA6HUD" then
			task.defer(hideOldRadar)
		end
	end)

	local roadsReady = false
	local function countLiveRoads(): number
		local found = 0
		for _, inst in workspace:GetDescendants() do
			if inst:IsA("BasePart") and (inst.Name == "RoadX" or inst.Name == "RoadZ") then
				found += 1
			end
		end
		return found
	end

	local function paintRoad(x: number, z: number, width: number, depth: number)
		local bar = Instance.new("Frame")
		bar.Name = "Road"
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.Size = UDim2.fromOffset(math.max(4, width * SCALE), math.max(4, depth * SCALE))
		bar.Position = UDim2.new(0.5, x * SCALE, 0.5, z * SCALE)
		bar.BackgroundColor3 = ROAD_COLOR
		bar.BorderSizePixel = 0
		bar.ZIndex = 1
		bar.Parent = map
	end

	-- Запасная сетка Vice Beach, если асфальт ещё не приехал с сервера.
	local function paintFallback()
		local coords = { -360, -240, -120, 0, 120, 240, 360 }
		for _, z in coords do
			paintRoad(0, z, 720, 30)
		end
		for _, x in coords do
			paintRoad(x, 0, 30, 720)
		end
	end

	local function paintLiveRoads()
		local found = 0
		for _, inst in workspace:GetDescendants() do
			if inst:IsA("BasePart") and (inst.Name == "RoadX" or inst.Name == "RoadZ") then
				paintRoad(inst.Position.X, inst.Position.Z, inst.Size.X, inst.Size.Z)
				found += 1
			end
		end
		return found
	end

	type Blip = { frame: Frame, x: number, z: number }
	local blips: { Blip } = {}

	local function blip(color: Color3, px: number, x: number, z: number): Blip
		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(px, px)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.BackgroundColor3 = color
		dot.BorderSizePixel = 0
		dot.ZIndex = 4
		dot.Parent = clip
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = dot
		local item = { frame = dot, x = x, z = z }
		table.insert(blips, item)
		return item
	end

	local depot = blip(Color3.fromRGB(255, 196, 40), 18, Config.Depot.BuildingCenter.X, Config.Depot.BuildingCenter.Z)
	depot.frame.ZIndex = 5
	local depotMark = Instance.new("TextLabel")
	depotMark.Size = UDim2.fromScale(1, 1)
	depotMark.BackgroundTransparency = 1
	depotMark.Text = "T"
	depotMark.TextColor3 = Color3.fromRGB(20, 20, 22)
	depotMark.TextScaled = true
	depotMark.Font = Enum.Font.GothamBlack
	depotMark.ZIndex = 6
	depotMark.Parent = depot.frame

	for _, route in Config.Job.Routes do
		blip(Color3.fromRGB(80, 210, 255), 11, route.Pickup.X, route.Pickup.Z)
	end

	for _, side in Config.SideJobs do
		local dot = blip(Color3.fromRGB(120, 220, 140), 12, side.Giver.X, side.Giver.Z)
		local mark = Instance.new("TextLabel")
		mark.Size = UDim2.fromScale(1, 1)
		mark.BackgroundTransparency = 1
		mark.Text = "!"
		mark.TextColor3 = Color3.fromRGB(16, 28, 18)
		mark.TextScaled = true
		mark.Font = Enum.Font.GothamBlack
		mark.Parent = dot.frame
	end

	local job = blip(Color3.fromRGB(255, 90, 70), 14, 0, 0)
	job.frame.Visible = false
	job.frame.ZIndex = 7
	local sideTarget = blip(Color3.fromRGB(255, 255, 255), 10, 0, 0)
	sideTarget.frame.Visible = false
	sideTarget.frame.ZIndex = 7

	local arrow = Instance.new("TextLabel")
	arrow.Name = "Arrow"
	arrow.Size = UDim2.fromOffset(24, 24)
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.fromScale(0.5, 0.5)
	arrow.BackgroundTransparency = 1
	arrow.Text = "▲"
	arrow.TextColor3 = Color3.new(1, 1, 1)
	arrow.TextSize = 18
	arrow.Font = Enum.Font.GothamBlack
	arrow.ZIndex = 8
	arrow.Parent = clip

	local north = Instance.new("TextLabel")
	north.Name = "North"
	north.Size = UDim2.fromOffset(18, 16)
	north.AnchorPoint = Vector2.new(0.5, 0)
	north.Position = UDim2.new(0.5, 0, 0, 6)
	north.BackgroundTransparency = 1
	north.Text = "N"
	north.TextColor3 = Color3.fromRGB(232, 196, 120)
	north.TextSize = 14
	north.Font = Enum.Font.GothamBlack
	north.ZIndex = 9
	north.Parent = clip

	local function readTarget(name: string, item: Blip)
		local target = player:GetAttribute(name)
		local show = typeof(target) == "Vector3"
		item.frame.Visible = show
		if show and typeof(target) == "Vector3" then
			item.x = target.X
			item.z = target.Z
		end
	end

	local waited = 0
	local sinceScan = 0
	RunService.Heartbeat:Connect(function(dt)
		hideOldRadar()
		if not roadsReady then
			waited += dt
			sinceScan += dt
			if sinceScan > 0.5 then
				sinceScan = 0
				local found = countLiveRoads()
				if found >= 40 or (waited > 8 and found >= 7) then
					paintLiveRoads()
					roadsReady = true
					print("MINIMAP north-up roads=" .. found)
				elseif waited > 8 then
					paintFallback()
					roadsReady = true
					print("MINIMAP north-up fallback")
				end
			end
		end

		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			return
		end
		readTarget("JobBlip", job)
		readTarget("SideBlip", sideTarget)

		local px, pz = root.Position.X, root.Position.Z
		map.Position = UDim2.new(0.5, -px * SCALE, 0.5, -pz * SCALE)

		local look = root.CFrame.LookVector
		arrow.Rotation = math.deg(math.atan2(look.X, -look.Z))

		for _, item in blips do
			if item.frame.Visible then
				local dx = (item.x - px) * SCALE
				local dz = (item.z - pz) * SCALE
				local mag = math.sqrt(dx * dx + dz * dz)
				if mag > RIM then
					dx = dx / mag * RIM
					dz = dz / mag * RIM
				end
				item.frame.Position = UDim2.new(0.5, dx, 0.5, dz)
			end
		end
	end)
end

return Minimap
