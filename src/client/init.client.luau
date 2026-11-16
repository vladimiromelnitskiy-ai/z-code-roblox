--!strict
-- Client entry point (StarterPlayerScripts.Client): главное меню и уведомления

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = require(ReplicatedStorage:WaitForChild("Shared"))

local GOLD = Color3.fromRGB(250, 200, 60)
local GREEN = Color3.fromRGB(70, 170, 90)
local GREEN_HOVER = Color3.fromRGB(90, 195, 115)
local DARK = Color3.fromRGB(16, 18, 24)
local CARD = Color3.fromRGB(28, 31, 40)
local CARD_HOVER = Color3.fromRGB(45, 49, 63)
local CARD_SELECTED = Color3.fromRGB(45, 49, 63)
local STROKE_IDLE = Color3.fromRGB(55, 60, 75)
local TEXT_DIM = Color3.fromRGB(150, 154, 165)

local function round(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
	return corner
end

local function stroke(parent: Instance, color: Color3, thickness: number?)
	local uiStroke = Instance.new("UIStroke")
	uiStroke.Color = color
	uiStroke.Thickness = thickness or 2
	uiStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	uiStroke.Parent = parent
	return uiStroke
end

-- === ГЛАВНОЕ МЕНЮ ===

local function buildMenu()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "MainMenu"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 100

	local shade = Instance.new("Frame")
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = DARK
	shade.BackgroundTransparency = 0 -- плотный, полный цвет
	shade.BorderSizePixel = 0
	shade.Parent = gui
	local shadeGradient = Instance.new("UIGradient")
	shadeGradient.Rotation = 90
	shadeGradient.Color = ColorSequence.new(Color3.fromRGB(24, 28, 40), Color3.fromRGB(10, 12, 18))
	shadeGradient.Parent = shade

	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromOffset(0, 90)
	title.Position = UDim2.new(0.5, 0, 0.16, 0)
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.BackgroundTransparency = 1
	title.Text = "LONDON CABS"
	title.TextColor3 = GOLD
	title.TextScaled = true
	title.Font = Enum.Font.GothamBlack
	title.Parent = gui

	local subtitle = Instance.new("TextLabel")
	subtitle.Size = UDim2.fromOffset(0, 26)
	subtitle.Position = UDim2.new(0.5, 0, 0.25, 0)
	subtitle.AnchorPoint = Vector2.new(0.5, 0)
	subtitle.BackgroundTransparency = 1
	subtitle.Text = "городской ролеплей · такси · Лондон"
	subtitle.TextColor3 = TEXT_DIM
	subtitle.TextScaled = true
	subtitle.Font = Enum.Font.Gotham
	subtitle.Parent = gui

	local offlineButton: TextButton
	local offlineStroke: UIStroke
	local multiplayerButton: TextButton
	local multiplayerStroke: UIStroke
	local playButton: TextButton
	local playLabel: TextLabel
	local selectedMode: string? = nil

	local function selectMode(text: string)
		selectedMode = text
		local isOffline = text == "ОФФЛАЙН"
		offlineButton.BackgroundColor3 = isOffline and CARD_SELECTED or CARD
		multiplayerButton.BackgroundColor3 = (not isOffline) and CARD_SELECTED or CARD
		offlineStroke.Color = isOffline and GOLD or STROKE_IDLE
		multiplayerStroke.Color = (not isOffline) and GOLD or STROKE_IDLE
		playButton.BackgroundColor3 = GREEN
		playLabel.TextColor3 = Color3.new(1, 1, 1)
	end

	local function modeButton(text: string, position: UDim2): (TextButton, UIStroke)
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(250, 74)
		button.Position = position
		button.AnchorPoint = Vector2.new(0.5, 0)
		button.BackgroundColor3 = CARD
		button.Text = text
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextSize = 22
		button.Font = Enum.Font.GothamBold
		button.AutoButtonColor = false
		button.Parent = gui
		round(button, 12)
		local uiStroke = stroke(button, STROKE_IDLE, 2)

		button.MouseEnter:Connect(function()
			if selectedMode ~= text then
				TweenService:Create(button, TweenInfo.new(0.15), { BackgroundColor3 = CARD_HOVER }):Play()
			end
		end)
		button.MouseLeave:Connect(function()
			if selectedMode ~= text then
				TweenService:Create(button, TweenInfo.new(0.15), { BackgroundColor3 = CARD }):Play()
			end
		end)
		button.MouseButton1Click:Connect(function()
			selectMode(text)
		end)
		return button, uiStroke
	end

	offlineButton, offlineStroke = modeButton("ОФФЛАЙН", UDim2.new(0.5, -150, 0.42, 0))
	multiplayerButton, multiplayerStroke = modeButton("МУЛЬТИПЛЕЕР", UDim2.new(0.5, 150, 0.42, 0))

	playButton = Instance.new("TextButton")
	playButton.Size = UDim2.fromOffset(340, 84)
	playButton.Position = UDim2.new(0.5, 0, 0.62, 0)
	playButton.AnchorPoint = Vector2.new(0.5, 0)
	playButton.BackgroundColor3 = Color3.fromRGB(60, 66, 78)
	playButton.Text = ""
	playButton.AutoButtonColor = false
	playButton.Parent = gui
	round(playButton, 14)
	stroke(playButton, Color3.fromRGB(80, 190, 110), 3)

	playLabel = Instance.new("TextLabel")
	playLabel.Size = UDim2.fromScale(1, 1)
	playLabel.BackgroundTransparency = 1
	playLabel.Text = "ИГРАТЬ"
	playLabel.TextColor3 = TEXT_DIM
	playLabel.TextSize = 30
	playLabel.Font = Enum.Font.GothamBlack
	playLabel.Parent = playButton

	playButton.MouseEnter:Connect(function()
		if selectedMode then
			TweenService:Create(playButton, TweenInfo.new(0.15), { BackgroundColor3 = GREEN_HOVER }):Play()
		end
	end)
	playButton.MouseLeave:Connect(function()
		if selectedMode then
			TweenService:Create(playButton, TweenInfo.new(0.15), { BackgroundColor3 = GREEN }):Play()
		end
	end)

	playButton.MouseButton1Click:Connect(function()
		if not selectedMode then
			return
		end
		for _, child in gui:GetChildren() do
			if child:IsA("Frame") then
				TweenService:Create(child, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			elseif child:IsA("TextLabel") or child:IsA("TextButton") then
				TweenService:Create(child, TweenInfo.new(0.3), { BackgroundTransparency = 1, TextTransparency = 1 })
					:Play()
			end
		end
		task.delay(0.45, function()
			gui:Destroy()
		end)
	end)

	gui.Parent = playerGui
end

buildMenu()

-- === УВЕДОМЛЕНИЯ ===

local function toast(text: string)
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "Toast"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(460, 64)
	frame.Position = UDim2.new(0.5, 0, 1, 20)
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.BackgroundColor3 = CARD
	frame.BackgroundTransparency = 0.08
	frame.Parent = gui
	round(frame, 12)
	stroke(frame, GOLD, 2)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextSize = 20
	label.Font = Enum.Font.GothamBold
	label.Parent = frame

	gui.Parent = playerGui

	TweenService:Create(frame, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 1, -100),
	}):Play()

	task.delay(3.2, function()
		local out = TweenService:Create(frame, TweenInfo.new(0.4), {
			Position = UDim2.new(0.5, 0, 1, 30),
			BackgroundTransparency = 1,
		})
		out:Play()
		TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		out.Completed:Wait()
		gui:Destroy()
	end)
end

-- Меню найма и катсцена в таксопарке
local DepotMenu = require(script:WaitForChild("DepotMenu"))
DepotMenu.start()

local HireCutscene = require(script:WaitForChild("HireCutscene"))
HireCutscene.start()

local remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
if remotes then
	local hired = remotes:WaitForChild("Hired", 10)
	if hired and hired:IsA("RemoteEvent") then
		hired.OnClientEvent:Connect(function()
			toast("Вы приняты! 🚕 Ваш кэб на стоянке")
		end)
	end
end

print(("[Client] %s v%s started"):format(Shared.Config.Game.Name, Shared.Config.Game.Version))
