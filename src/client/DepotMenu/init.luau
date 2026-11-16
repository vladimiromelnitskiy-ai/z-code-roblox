-- Меню найма в таксопарке: открывается автоматически при подходе к стойке.
-- «Работать в такси» → выбор машины → «Готово» → спавн за рулём выбранной.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local DepotMenu = {}

local GOLD = Color3.fromRGB(250, 200, 60)
local GREEN = Color3.fromRGB(70, 170, 90)
local CARD = Color3.fromRGB(28, 31, 40)
local CARD_SELECTED = Color3.fromRGB(52, 57, 72)
local STROKE_IDLE = Color3.fromRGB(55, 60, 75)
local TEXT_DIM = Color3.fromRGB(150, 154, 165)

local function round(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function stroke(parent: Instance, color: Color3, thickness: number?)
	local uiStroke = Instance.new("UIStroke")
	uiStroke.Color = color
	uiStroke.Thickness = thickness or 2
	uiStroke.Parent = parent
	return uiStroke
end

function DepotMenu.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
	if not remotes then
		return
	end
	local menuRemote = remotes:WaitForChild("DepotMenu", 10)
	local choiceRemote = remotes:WaitForChild("HireChoice", 10)
	if not (menuRemote and menuRemote:IsA("RemoteEvent") and choiceRemote and choiceRemote:IsA("RemoteEvent")) then
		return
	end

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "DepotMenu"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 90

	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 0.45
	dim.BorderSizePixel = 0
	dim.Visible = false
	dim.Parent = gui

	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromOffset(560, 520)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.BackgroundColor3 = Color3.fromRGB(22, 24, 31)
	panel.Parent = gui
	round(panel, 16)
	stroke(panel, GOLD, 2)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 64)
	title.BackgroundTransparency = 1
	title.Text = "TAXI DEPOT"
	title.TextColor3 = GOLD
	title.TextSize = 34
	title.Font = Enum.Font.GothamBlack
	title.Parent = panel

	local subtitle = Instance.new("TextLabel")
	subtitle.Size = UDim2.new(1, 0, 0, 26)
	subtitle.Position = UDim2.fromOffset(0, 62)
	subtitle.BackgroundTransparency = 1
	subtitle.Text = "устройство на работу"
	subtitle.TextColor3 = TEXT_DIM
	subtitle.TextSize = 16
	subtitle.Font = Enum.Font.Gotham
	subtitle.Parent = panel

	-- Шаг 1: кнопка «работать в такси»
	local workButton = Instance.new("TextButton")
	workButton.Size = UDim2.fromOffset(340, 74)
	workButton.Position = UDim2.new(0.5, 0, 0.38, 0)
	workButton.AnchorPoint = Vector2.new(0.5, 0)
	workButton.BackgroundColor3 = GREEN
	workButton.Text = "РАБОТАТЬ В ТАКСИ"
	workButton.TextColor3 = Color3.new(1, 1, 1)
	workButton.TextSize = 22
	workButton.Font = Enum.Font.GothamBold
	workButton.AutoButtonColor = true
	workButton.Parent = panel
	round(workButton, 12)
	stroke(workButton, Color3.fromRGB(90, 200, 120), 2)

	-- Шаг 2: выбор машины
	local chooseLabel = Instance.new("TextLabel")
	chooseLabel.Size = UDim2.new(1, 0, 0, 30)
	chooseLabel.Position = UDim2.fromOffset(0, 150)
	chooseLabel.BackgroundTransparency = 1
	chooseLabel.Text = "Выберите машину:"
	chooseLabel.TextColor3 = Color3.new(1, 1, 1)
	chooseLabel.TextSize = 20
	chooseLabel.Font = Enum.Font.GothamBold
	chooseLabel.Visible = false
	chooseLabel.Parent = panel

	local cardsRow = Instance.new("Frame")
	cardsRow.Size = UDim2.new(1, -40, 0, 170)
	cardsRow.Position = UDim2.new(0.5, 0, 0, 195)
	cardsRow.AnchorPoint = Vector2.new(0.5, 0)
	cardsRow.BackgroundTransparency = 1
	cardsRow.Visible = false
	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rowLayout.Padding = UDim.new(0, 12)
	rowLayout.Parent = cardsRow
	cardsRow.Parent = panel

	local selectedId: string? = nil
	local cardButtons: { { TextButton: TextButton, Stroke: UIStroke, Id: string } } = {}

	for _, variant in Config.Cab.Variants do
		local card = Instance.new("TextButton")
		card.Size = UDim2.fromOffset(150, 170)
		card.BackgroundColor3 = CARD
		card.AutoButtonColor = false
		card.Text = ""
		card.Parent = cardsRow
		round(card, 12)
		local cardStroke = stroke(card, STROKE_IDLE, 2)

		local swatch = Instance.new("Frame")
		swatch.Size = UDim2.new(1, -24, 0, 64)
		swatch.Position = UDim2.new(0.5, 0, 0, 12)
		swatch.AnchorPoint = Vector2.new(0.5, 0)
		swatch.BackgroundColor3 = Color3.fromRGB(variant.Color[1], variant.Color[2], variant.Color[3])
		swatch.BorderSizePixel = 0
		swatch.Parent = card
		round(swatch, 10)

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, -16, 0, 36)
		nameLabel.Position = UDim2.new(0.5, 0, 0, 82)
		nameLabel.AnchorPoint = Vector2.new(0.5, 0)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Text = variant.Name
		nameLabel.TextColor3 = Color3.new(1, 1, 1)
		nameLabel.TextSize = 15
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.TextWrapped = true
		nameLabel.Parent = card

		local speedLabel = Instance.new("TextLabel")
		speedLabel.Size = UDim2.new(1, -16, 0, 44)
		speedLabel.Position = UDim2.new(0.5, 0, 0, 118)
		speedLabel.AnchorPoint = Vector2.new(0.5, 0)
		speedLabel.BackgroundTransparency = 1
		speedLabel.Text = "Скорость: " .. tostring(variant.MaxSpeed)
		speedLabel.TextColor3 = TEXT_DIM
		speedLabel.TextSize = 13
		speedLabel.Font = Enum.Font.Gotham
		speedLabel.TextWrapped = true
		speedLabel.Parent = card

		table.insert(cardButtons, { TextButton = card, Stroke = cardStroke, Id = variant.Id })
		card.MouseButton1Click:Connect(function()
			selectedId = variant.Id
			for _, entry in cardButtons do
				entry.TextButton.BackgroundColor3 = (entry.Id == selectedId) and CARD_SELECTED or CARD
				entry.Stroke.Color = (entry.Id == selectedId) and GOLD or STROKE_IDLE
			end
			doneButton.BackgroundColor3 = GREEN
			doneLabel.TextColor3 = Color3.new(1, 1, 1)
		end)
	end

	-- Шаг 3: «Готово»
	local doneButton = Instance.new("TextButton")
	doneButton.Size = UDim2.fromOffset(300, 70)
	doneButton.Position = UDim2.new(0.5, 0, 1, -96)
	doneButton.AnchorPoint = Vector2.new(0.5, 0)
	doneButton.BackgroundColor3 = Color3.fromRGB(60, 66, 78)
	doneButton.Text = ""
	doneButton.AutoButtonColor = false
	doneButton.Visible = false
	doneButton.Parent = panel
	round(doneButton, 12)
	stroke(doneButton, Color3.fromRGB(80, 190, 110), 2)

	local doneLabel = Instance.new("TextLabel")
	doneLabel.Size = UDim2.fromScale(1, 1)
	doneLabel.BackgroundTransparency = 1
	doneLabel.Text = "ГОТОВО"
	doneLabel.TextColor3 = TEXT_DIM
	doneLabel.TextSize = 24
	doneLabel.Font = Enum.Font.GothamBlack
	doneLabel.Parent = doneButton

	local function resetFlow()
		selectedId = nil
		chooseLabel.Visible = false
		cardsRow.Visible = false
		doneButton.Visible = false
		workButton.Visible = true
		for _, entry in cardButtons do
			entry.TextButton.BackgroundColor3 = CARD
			entry.Stroke.Color = STROKE_IDLE
		end
		doneButton.BackgroundColor3 = Color3.fromRGB(60, 66, 78)
		doneLabel.TextColor3 = TEXT_DIM
	end

	workButton.MouseButton1Click:Connect(function()
		workButton.Visible = false
		dim.Visible = false
		panel.Visible = false
		-- Катсцена: сервер подводит игрока к стойке, работодатель говорит
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local cutsceneStart = remotes and remotes:FindFirstChild("CutsceneStart")
		if cutsceneStart and cutsceneStart:IsA("RemoteEvent") then
			cutsceneStart:FireServer()
		else
			chooseLabel.Visible = true
			cardsRow.Visible = true
			doneButton.Visible = true
		end
	end)

	doneButton.MouseButton1Click:Connect(function()
		if not selectedId then
			return
		end
		choiceRemote:FireServer(selectedId)
		dim.Visible = false
		panel.Visible = false
		task.delay(0.5, resetFlow)
	end)

	gui.Parent = playerGui

	menuRemote.OnClientEvent:Connect(function(open: boolean, stage: string?)
		if open and stage == "cutscene" then
			-- панель скрыта: играет катсцена (модуль HireCutscene)
			dim.Visible = false
			panel.Visible = false
			return
		end
		dim.Visible = open
		panel.Visible = open
		if open then
			resetFlow()
			if stage == "cars" then
				-- после катсцены сразу к выбору машины
				workButton.Visible = false
				chooseLabel.Visible = true
				cardsRow.Visible = true
				doneButton.Visible = true
			end
			panel.Position = UDim2.new(0.5, 0, 0.5, 30)
			TweenService:Create(panel, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Position = UDim2.fromScale(0.5, 0.5),
			}):Play()
		end
	end)
end

return DepotMenu
