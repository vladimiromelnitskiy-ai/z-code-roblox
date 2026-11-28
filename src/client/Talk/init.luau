-- Короткий разговор по E: реплика прохожего и два ответа. Это не меню игры.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Talk = {}

function Talk.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
	local talk = remotes and remotes:WaitForChild("Talk", 10)
	if not (talk and talk:IsA("RemoteEvent")) then
		return
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "Talk"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 30
	gui.Enabled = false
	gui.Parent = playerGui

	local card = Instance.new("Frame")
	card.Size = UDim2.fromOffset(520, 150)
	card.Position = UDim2.new(0.5, 0, 1, -40)
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
	card.BackgroundTransparency = 0.08
	card.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = card

	local line = Instance.new("TextLabel")
	line.Size = UDim2.new(1, -28, 0, 64)
	line.Position = UDim2.fromOffset(14, 12)
	line.BackgroundTransparency = 1
	line.TextColor3 = Color3.fromRGB(245, 240, 230)
	line.TextSize = 22
	line.Font = Enum.Font.GothamMedium
	line.TextWrapped = true
	line.TextXAlignment = Enum.TextXAlignment.Left
	line.TextYAlignment = Enum.TextYAlignment.Top
	line.Parent = card

	local function replyButton(x: number): TextButton
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(230, 44)
		button.Position = UDim2.fromOffset(x, 92)
		button.BackgroundColor3 = Color3.fromRGB(46, 52, 64)
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextSize = 18
		button.Font = Enum.Font.GothamBold
		button.AutoButtonColor = true
		button.Parent = card
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0, 10)
		round.Parent = button
		button.MouseButton1Click:Connect(function()
			gui.Enabled = false
		end)
		return button
	end

	local left = replyButton(16)
	local right = replyButton(270)

	talk.OnClientEvent:Connect(function(said: string, a: string, b: string)
		line.Text = said
		left.Text = a
		right.Text = b
		gui.Enabled = true
	end)
end

return Talk
