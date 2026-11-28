-- Баланс, текст заказа и кнопка завершения смены. Данные — атрибуты игрока.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local HUD = {}

local GOLD = Color3.fromRGB(250, 200, 60)
local CARD = Color3.fromRGB(22, 24, 31)

local function corner(parent: Instance, radius: number)
	local ui = Instance.new("UICorner")
	ui.CornerRadius = UDim.new(0, radius)
	ui.Parent = parent
end

function HUD.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
	local endShift = remotes and remotes:WaitForChild("EndShift", 10)
	if not (endShift and endShift:IsA("RemoteEvent")) then
		return
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "JobHUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 20
	gui.Enabled = false

	local balance = Instance.new("TextLabel")
	balance.Size = UDim2.new(0.9, 0, 0, 36)
	balance.Position = UDim2.new(0.5, 0, 0, 18)
	balance.AnchorPoint = Vector2.new(0.5, 0)
	balance.BackgroundTransparency = 1
	balance.Text = ""
	balance.TextColor3 = GOLD
	balance.TextSize = 28
	balance.Font = Enum.Font.GothamBlack
	balance.Parent = gui

	local hint = Instance.new("TextLabel")
	hint.Size = UDim2.new(0.92, 0, 0, 52)
	hint.Position = UDim2.new(0.5, 0, 0, 54)
	hint.AnchorPoint = Vector2.new(0.5, 0)
	hint.BackgroundTransparency = 1
	hint.Text = ""
	hint.TextColor3 = Color3.new(1, 1, 1)
	hint.TextSize = 18
	hint.Font = Enum.Font.Gotham
	hint.TextWrapped = true
	hint.Parent = gui

	local button = Instance.new("TextButton")
	button.Size = UDim2.fromOffset(280, 52)
	button.Position = UDim2.new(0.5, 0, 0, 112)
	button.AnchorPoint = Vector2.new(0.5, 0)
	button.BackgroundColor3 = CARD
	button.Text = "ЗАВЕРШИТЬ СМЕНУ"
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextSize = 18
	button.Font = Enum.Font.GothamBold
	button.AutoButtonColor = true
	button.Visible = false
	button.Parent = gui
	corner(button, 12)
	local stroke = Instance.new("UIStroke")
	stroke.Color = GOLD
	stroke.Thickness = 2
	stroke.Parent = button

	button.MouseButton1Click:Connect(function()
		endShift:FireServer()
	end)

	local stars = Instance.new("TextLabel")
	stars.Size = UDim2.new(0.9, 0, 0, 28)
	stars.Position = UDim2.new(0.5, 0, 0, 168)
	stars.AnchorPoint = Vector2.new(0.5, 0)
	stars.BackgroundTransparency = 1
	stars.Text = ""
	stars.TextColor3 = Color3.fromRGB(255, 70, 70)
	stars.TextSize = 26
	stars.Font = Enum.Font.GothamBlack
	stars.Parent = gui

	local body = Instance.new("TextLabel")
	body.Size = UDim2.new(0.9, 0, 0, 24)
	body.Position = UDim2.new(0.5, 0, 0, 196)
	body.AnchorPoint = Vector2.new(0.5, 0)
	body.BackgroundTransparency = 1
	body.Text = ""
	body.TextColor3 = Color3.fromRGB(210, 170, 130)
	body.TextSize = 18
	body.Font = Enum.Font.GothamBold
	body.Parent = gui

	local function refresh()
		local money = player:GetAttribute("Money")
		local visible = typeof(money) == "number"
		gui.Enabled = visible
		if not visible then
			return
		end
		balance.Text = Config.Economy.CurrencySymbol .. " " .. tostring(money)
		local phase = player:GetAttribute("JobPhase")
		local text = player:GetAttribute("JobHint")
		local meters = player:GetAttribute("JobMeters")
		local line = if typeof(text) == "string" then text else ""
		if typeof(meters) == "number" and meters >= 0 then
			line ..= "  ·  " .. tostring(meters) .. " стадов"
		end
		hint.Text = line
		button.Visible = phase == "pickup" or phase == "dropoff" or phase == "paid"
		local wanted = player:GetAttribute("Wanted")
		stars.Text = if wanted == 1 then "★  РОЗЫСК" else ""
		local dent = player:GetAttribute("CabDamage")
		body.Text = if typeof(dent) == "number" and dent > 0 then "КУЗОВ " .. tostring(math.floor(dent)) .. "%" else ""
	end

	player:GetAttributeChangedSignal("Money"):Connect(refresh)
	player:GetAttributeChangedSignal("Wanted"):Connect(refresh)
	player:GetAttributeChangedSignal("CabDamage"):Connect(refresh)
	player:GetAttributeChangedSignal("JobPhase"):Connect(refresh)
	player:GetAttributeChangedSignal("JobHint"):Connect(refresh)
	player:GetAttributeChangedSignal("JobMeters"):Connect(refresh)
	refresh()

	gui.Parent = playerGui
end

return HUD
