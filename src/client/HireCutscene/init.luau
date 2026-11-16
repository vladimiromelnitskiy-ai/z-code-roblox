-- Кинематографичная катсцена найма: плавная камера по кадрам, субтитры диалога,
-- работодатель на сервере следит за игроком и жестикулирует.
-- Никаких телепортов персонажа и жёстких якорей — только камера и интерфейс.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local HireCutscene = {}

local GOLD = Color3.fromRGB(250, 200, 60)
local CARD = Color3.fromRGB(22, 24, 31)

local function smoothstep(a: number, b: number, t: number): number
	local x = math.clamp((t - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end

local function playDialogue(lines, totalDuration)
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "CutsceneDialogue"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 95

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(0, 760, 0, 96)
	bar.Position = UDim2.new(0.5, 0, 1, -130)
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.BackgroundColor3 = CARD
	bar.BackgroundTransparency = 0.1
	bar.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = bar
	local stroke = Instance.new("UIStroke")
	stroke.Color = GOLD
	stroke.Thickness = 2
	stroke.Parent = bar

	local speaker = Instance.new("TextLabel")
	speaker.Size = UDim2.new(1, -40, 0, 30)
	speaker.Position = UDim2.new(0, 20, 0, 10)
	speaker.BackgroundTransparency = 1
	speaker.Text = "РАБОТОДАТЕЛЬ · TAXI COMPANY"
	speaker.TextColor3 = GOLD
	speaker.TextSize = 16
	speaker.Font = Enum.Font.GothamBold
	speaker.TextXAlignment = Enum.TextXAlignment.Left
	speaker.Parent = bar

	local line = Instance.new("TextLabel")
	line.Size = UDim2.new(1, -40, 0, 44)
	line.Position = UDim2.new(0, 20, 0, 42)
	line.BackgroundTransparency = 1
	line.Text = ""
	line.TextColor3 = Color3.new(1, 1, 1)
	line.TextSize = 20
	line.Font = Enum.Font.Gotham
	line.TextXAlignment = Enum.TextXAlignment.Left
	line.TextWrapped = true
	line.Parent = bar

	gui.Parent = playerGui

	task.spawn(function()
		task.wait(0.8)
		for _, entry in Config.Cutscene.Lines do
			line.Text = entry.Text
			line.TextTransparency = 1
			TweenService:Create(line, TweenInfo.new(0.25), { TextTransparency = 0 }):Play()
			task.wait(entry.Hold)
			local out = TweenService:Create(line, TweenInfo.new(0.2), { TextTransparency = 1 })
			out:Play()
			out.Completed:Wait()
			task.wait(0.25) -- пауза между репликами
		end
		gui:Destroy()
	end)

	task.delay(totalDuration + 0.5, function()
		if gui.Parent then
			gui:Destroy()
		end
	end)
end

function HireCutscene.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
	if not remotes then
		return
	end
	local menuRemote = remotes:WaitForChild("DepotMenu", 10)
	local doneRemote = remotes:WaitForChild("CutsceneDone", 10)
	if not (menuRemote and doneRemote and menuRemote:IsA("RemoteEvent")) then
		return
	end

	menuRemote.OnClientEvent:Connect(function(open: boolean, stage: string?)
		if not open or stage ~= "cutscene" then
			return
		end

		local camera = workspace.CurrentCamera
		local player = Players.LocalPlayer
		local character = player.Character
		if not character then
			doneRemote:FireServer()
			return
		end

		local D = Config.Depot
		local cx, cz = D.BuildingCenter.X, D.BuildingCenter.Z
		local deskPos = Vector3.new(D.Desk.X, 4.6, D.Desk.Z)
		local clerkPos = Vector3.new(D.Clerk.X, 4.8, D.Clerk.Z)

		local root = character:FindFirstChild("HumanoidRootPart")
		local playerHead = (root and root:IsA("BasePart") and root.Position) or Vector3.new(D.Desk.X, 5, D.Desk.Z)

		-- Кадры: вход → стойка → приближение к работодателю → через плечо игрока
		local keyframes = {
			CFrame.lookAt(Vector3.new(cx, 4.2, cz + 26), deskPos),
			CFrame.lookAt(Vector3.new(D.Desk.X, 4.4, D.Desk.Z + 8.5), clerkPos),
			CFrame.lookAt(Vector3.new(D.Clerk.X, 4.9, D.Clerk.Z + 4.2), clerkPos + Vector3.new(0, 0.4, 0)),
			CFrame.lookAt(playerHead + Vector3.new(0, 1.6, 6.5), clerkPos),
		}

		local lines = Config.Cutscene.Lines
		local totalDuration = 1.2
		for _, entry in lines do
			totalDuration += entry.Hold + 0.45
		end

		local savedCF = camera.CFrame
		camera.CameraType = Enum.CameraType.Scriptable

		playDialogue(lines, totalDuration)

		local startTime = os.clock()
		local connection
		connection = RunService.RenderStepped:Connect(function()
			local t = (os.clock() - startTime) / totalDuration
			if t >= 1 then
				connection:Disconnect()
				-- плавный возврат камеры и управление игроку
				local back = TweenService:Create(camera, TweenInfo.new(0.6), { CFrame = savedCF })
				back:Play()
				back.Completed:Wait()
				camera.CameraType = Enum.CameraType.Custom
				doneRemote:FireServer()
				return
			end
			local scaled = t * (#keyframes - 1)
			local index = math.min(math.floor(scaled), #keyframes - 2)
			local alpha = smoothstep(0, 1, scaled - index)
			camera.CFrame = keyframes[index + 1]:Lerp(keyframes[index + 2], alpha)
		end)

		-- Страховка: не висеть вечно
		task.delay(totalDuration + 4, function()
			if connection.Connected then
				connection:Disconnect()
				camera.CameraType = Enum.CameraType.Custom
				doneRemote:FireServer()
			end
		end)
	end)
end

return HireCutscene
