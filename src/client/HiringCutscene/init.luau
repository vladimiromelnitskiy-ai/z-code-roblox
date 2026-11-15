-- Катсцена найма: приёмная камера облетает стойку, здание и стоянку,
-- затем возвращает управление. Запускается событием Hired с сервера.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local HiringCutscene = {}

local function smoothstep(a: number, b: number, t: number): number
	local x = math.clamp((t - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end

local function showBanner(text: string, duration: number)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "HiringBanner"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 50

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 0.22)
	label.Position = UDim2.fromScale(0, 0.12)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(255, 230, 120)
	label.TextStrokeTransparency = 0.3
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextTransparency = 1
	label.Parent = gui

	gui.Parent = playerGui

	local tweenIn = TweenService:Create(label, TweenInfo.new(0.5), { TextTransparency = 0 })
	tweenIn:Play()
	task.delay(duration - 0.6, function()
		local tweenOut = TweenService:Create(label, TweenInfo.new(0.5), { TextTransparency = 1 })
		tweenOut:Play()
		tweenOut.Completed:Wait()
		gui:Destroy()
	end)
end

function HiringCutscene.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local hired = remotes:WaitForChild("Hired")

	hired.OnClientEvent:Connect(function()
		local camera = workspace.CurrentCamera
		local player = Players.LocalPlayer
		local character = player.Character
		if not character then
			return
		end

		-- замираем на время катсцены
		local hrp = character:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			hrp.Anchored = true
		end

		local D = Config.Depot
		local floorTop = 0.4
		local cx, cz = D.BuildingCenter.X, D.BuildingCenter.Z

		-- Ключевые кадры: стойка → вид на здание → стоянка кэбов
		local keyframes = {
			CFrame.lookAt(
				Vector3.new(D.Desk.X, floorTop + 4.2, D.Desk.Z + 8),
				Vector3.new(D.Clerk.X, floorTop + 4.5, D.Clerk.Z)
			),
			CFrame.lookAt(Vector3.new(cx, 26, cz + 34), Vector3.new(cx, 6, cz)),
			CFrame.lookAt(
				Vector3.new(D.Parking.Center.X, 24, D.Parking.SpotZ + 32),
				Vector3.new(D.Parking.Center.X, 2, D.Parking.SpotZ)
			),
		}

		showBanner(Config.Cutscene.Message, Config.Cutscene.Duration)

		camera.CameraType = Enum.CameraType.Scriptable
		local startTime = os.clock()
		local duration = Config.Cutscene.Duration

		local connection
		connection = game:GetService("RunService").RenderStepped:Connect(function()
			local t = (os.clock() - startTime) / duration
			if t >= 1 then
				connection:Disconnect()
				camera.CameraType = Enum.CameraType.Custom
				return
			end
			-- три равных отрезка с плавными переходами
			local scaled = t * 3
			local index = math.min(math.floor(scaled), 2)
			local alpha = smoothstep(0, 1, scaled - index)
			local cf = keyframes[index + 1]:Lerp(keyframes[index + 2], alpha)
			camera.CFrame = cf
		end)

		-- страховка: вернуть камеру и персонажа даже если рендер прервался
		task.delay(duration + 0.1, function()
			if connection.Connected then
				connection:Disconnect()
			end
			camera.CameraType = Enum.CameraType.Custom
			if hrp and hrp:IsA("BasePart") then
				hrp.Anchored = false
			end
		end)
	end)
end

return HiringCutscene
