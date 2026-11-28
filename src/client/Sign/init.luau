-- Короткая катсцена подписи договора. Кнопок выбора нет.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Sign = {}

function Sign.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
	local signStart = remotes and remotes:WaitForChild("SignStart", 10)
	local signDone = remotes and remotes:WaitForChild("SignDone", 10)
	if not (signStart and signStart:IsA("RemoteEvent") and signDone and signDone:IsA("RemoteEvent")) then
		return
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "Sign"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 40
	gui.Enabled = false
	gui.Parent = playerGui

	local caption = Instance.new("TextLabel")
	caption.Size = UDim2.new(0.7, 0, 0, 48)
	caption.Position = UDim2.new(0.5, 0, 0.78, 0)
	caption.AnchorPoint = Vector2.new(0.5, 0)
	caption.BackgroundTransparency = 1
	caption.Text = "Подписываю договор. Первая смена в городе."
	caption.TextColor3 = Color3.fromRGB(245, 240, 230)
	caption.TextSize = 26
	caption.Font = Enum.Font.GothamMedium
	caption.Parent = gui

	local busy = false
	signStart.OnClientEvent:Connect(function()
		if busy then
			return
		end
		busy = true
		local camera = workspace.CurrentCamera
		local savedType = camera.CameraType
		local saved = camera.CFrame
		camera.CameraType = Enum.CameraType.Scriptable
		local desk = Config.Depot.Desk
		local focus = Vector3.new(desk.X, 4.3, desk.Z)
		camera.CFrame = CFrame.lookAt(focus + Vector3.new(1.6, 2.6, 3.4), focus)
		gui.Enabled = true
		task.delay(4.2, function()
			gui.Enabled = false
			camera.CFrame = saved
			camera.CameraType = savedType
			signDone:FireServer()
			busy = false
		end)
	end)
end

return Sign
