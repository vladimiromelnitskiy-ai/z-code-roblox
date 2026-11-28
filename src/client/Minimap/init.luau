-- Круглая карта у ног: игрок в центре, вперёд экрана — вперёд персонажа.
-- Дороги из Config.City, метка заказа из атрибута JobBlip.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Minimap = {}

local SCALE = 0.42

function Minimap.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local city = Config.City

	local gui = Instance.new("ScreenGui")
	gui.Name = "Minimap"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 12
	gui.Parent = playerGui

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
	map.BackgroundTransparency = 1
	map.AnchorPoint = Vector2.new(0.5, 0.5)
	map.Position = UDim2.fromScale(0.5, 0.5)
	map.Parent = clip

	local function road(size: UDim2)
		local bar = Instance.new("Frame")
		bar.Size = size
		bar.AnchorPoint = Vector2.new(0.5, 0.5)
		bar.BackgroundColor3 = Color3.fromRGB(168, 164, 156)
		bar.BorderSizePixel = 0
		bar.Parent = map
		return bar
	end

	local half = city.MapSize / 2
	local verticals: { Frame } = {}
	for _, x in city.VerticalRoadsX do
		table.insert(verticals, road(UDim2.fromOffset(5, half * 2 * SCALE)))
		verticals[#verticals]:SetAttribute("WorldX", x)
	end
	local horizontals: { Frame } = {}
	for _, z in city.HorizontalRoadsZ do
		table.insert(horizontals, road(UDim2.fromOffset(half * 2 * SCALE, 5)))
		horizontals[#horizontals]:SetAttribute("WorldZ", z)
	end

	local river = Instance.new("Frame")
	river.Size = UDim2.fromOffset(half * 2 * SCALE, (city.River.Far - city.River.Near) * SCALE)
	river.AnchorPoint = Vector2.new(0.5, 0.5)
	river.BackgroundColor3 = Color3.fromRGB(70, 110, 140)
	river.BorderSizePixel = 0
	river.Parent = map

	local function blip(color: Color3, px: number): Frame
		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(px, px)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.BackgroundColor3 = color
		dot.BorderSizePixel = 0
		dot.Visible = false
		dot.Parent = map
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = dot
		return dot
	end

	local depot = blip(Color3.fromRGB(255, 196, 40), 18)
	depot.Visible = true
	depot.ZIndex = 4
	local depotMark = Instance.new("TextLabel")
	depotMark.Size = UDim2.fromScale(1, 1)
	depotMark.BackgroundTransparency = 1
	depotMark.Text = "T"
	depotMark.TextColor3 = Color3.fromRGB(20, 20, 22)
	depotMark.TextScaled = true
	depotMark.Font = Enum.Font.GothamBlack
	depotMark.ZIndex = 5
	depotMark.Parent = depot

	local questDots: { Frame } = {}
	for _, route in Config.Job.Routes do
		local dot = blip(Color3.fromRGB(80, 210, 255), 11)
		dot.Visible = true
		dot.ZIndex = 3
		dot:SetAttribute("WorldX", route.Pickup.X)
		dot:SetAttribute("WorldZ", route.Pickup.Z)
		table.insert(questDots, dot)
	end
	local job = blip(Color3.fromRGB(255, 90, 70), 14)
	job.ZIndex = 6

	local sideDots: { Frame } = {}
	for _, side in Config.SideJobs do
		local dot = blip(Color3.fromRGB(120, 220, 140), 12)
		dot.Visible = true
		dot.ZIndex = 3
		dot:SetAttribute("WorldX", side.Giver.X)
		dot:SetAttribute("WorldZ", side.Giver.Z)
		local mark = Instance.new("TextLabel")
		mark.Size = UDim2.fromScale(1, 1)
		mark.BackgroundTransparency = 1
		mark.Text = "!"
		mark.TextColor3 = Color3.fromRGB(16, 28, 18)
		mark.TextScaled = true
		mark.Font = Enum.Font.GothamBlack
		mark.Parent = dot
		table.insert(sideDots, dot)
	end
	local sideTarget = blip(Color3.fromRGB(255, 255, 255), 10)
	sideTarget.ZIndex = 6

	local arrow = Instance.new("TextLabel")
	arrow.Size = UDim2.fromOffset(24, 24)
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Position = UDim2.fromScale(0.5, 0.5)
	arrow.BackgroundTransparency = 1
	arrow.Text = "▲"
	arrow.TextColor3 = Color3.new(1, 1, 1)
	arrow.TextSize = 18
	arrow.Font = Enum.Font.GothamBlack
	arrow.ZIndex = 3
	arrow.Parent = clip

	local function place(frame: Frame, x: number, z: number, px: number, pz: number, clampToRim: boolean?)
		local dx = (x - px) * SCALE
		local dz = (z - pz) * SCALE
		if clampToRim then
			local limit = 78
			local mag = math.sqrt(dx * dx + dz * dz)
			if mag > limit then
				dx = dx / mag * limit
				dz = dz / mag * limit
			end
		end
		frame.Position = UDim2.new(0.5, dx, 0.5, dz)
	end

	RunService.RenderStepped:Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			return
		end
		local px, pz = root.Position.X, root.Position.Z
		local look = root.CFrame.LookVector
		local yaw = math.atan2(-look.X, -look.Z)
		map.Rotation = -math.deg(yaw)
		for _, bar in verticals do
			local x = bar:GetAttribute("WorldX")
			if typeof(x) == "number" then
				place(bar, x, 0, px, pz)
			end
		end
		for _, bar in horizontals do
			local z = bar:GetAttribute("WorldZ")
			if typeof(z) == "number" then
				place(bar, 0, z, px, pz)
			end
		end
		place(river, 0, (city.River.Near + city.River.Far) / 2, px, pz, false)
		local depotPos = Config.Depot.BuildingCenter
		place(depot, depotPos.X, depotPos.Z, px, pz, true)
		for _, dot in questDots do
			local qx = dot:GetAttribute("WorldX")
			local qz = dot:GetAttribute("WorldZ")
			if typeof(qx) == "number" and typeof(qz) == "number" then
				place(dot, qx, qz, px, pz, true)
			end
		end
		for _, dot in sideDots do
			local sx = dot:GetAttribute("WorldX")
			local sz = dot:GetAttribute("WorldZ")
			if typeof(sx) == "number" and typeof(sz) == "number" then
				place(dot, sx, sz, px, pz, true)
			end
		end
		local side = player:GetAttribute("SideBlip")
		if typeof(side) == "Vector3" then
			sideTarget.Visible = true
			place(sideTarget, side.X, side.Z, px, pz, true)
		else
			sideTarget.Visible = false
		end
		local target = player:GetAttribute("JobBlip")
		if typeof(target) == "Vector3" then
			job.Visible = true
			place(job, target.X, target.Z, px, pz, true)
		else
			job.Visible = false
		end
	end)
end

return Minimap
