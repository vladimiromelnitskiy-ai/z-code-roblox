--!strict
-- Клиент: разговор, подпись в депо, камера и миникарта. Стартового меню нет.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage:WaitForChild("Shared"))

local Talk = require(script:WaitForChild("Talk"))
Talk.start()

local Sign = require(script:WaitForChild("Sign"))
Sign.start()

local Camera = require(script:WaitForChild("Camera"))
Camera.start()

local Minimap = require(script:WaitForChild("Minimap"))
Minimap.start()

local HUD = require(script:WaitForChild("HUD"))
HUD.start()

local Fist = require(script:WaitForChild("Fist"))
Fist.start()

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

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
	frame.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
	frame.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = frame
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
		frame:Destroy()
		gui:Destroy()
	end)
end

local remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
if remotes then
	local hired = remotes:WaitForChild("Hired", 10)
	if hired and hired:IsA("RemoteEvent") then
		hired.OnClientEvent:Connect(function()
			toast("Вы на смене. Найдите пассажира и нажмите E")
		end)
	end
end

print(("[Client] %s v%s started"):format(Shared.Config.Game.Name, Shared.Config.Game.Version))
