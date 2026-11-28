--!strict
-- Server entry point (ServerScriptService.Server)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = require(ReplicatedStorage:WaitForChild("Shared"))

-- Быстрый респавн вместо пяти секунд ожидания
Players.RespawnTime = 2

-- Ремоуты (до старта модулей)
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local hired = Instance.new("RemoteEvent")
hired.Name = "Hired"
hired.Parent = remotes

local talk = Instance.new("RemoteEvent")
talk.Name = "Talk"
talk.Parent = remotes

local signStart = Instance.new("RemoteEvent")
signStart.Name = "SignStart"
signStart.Parent = remotes

local signDone = Instance.new("RemoteEvent")
signDone.Name = "SignDone"
signDone.Parent = remotes

local endShift = Instance.new("RemoteEvent")
endShift.Name = "EndShift"
endShift.Parent = remotes

local punch = Instance.new("RemoteEvent")
punch.Name = "Punch"
punch.Parent = remotes

local City = require(script:WaitForChild("City"))
local NPC = require(script:WaitForChild("NPC"))
local TaxiDepot = require(script:WaitForChild("TaxiDepot"))
local TaxiJob = require(script:WaitForChild("TaxiJob"))
local SideJobs = require(script:WaitForChild("SideJobs"))
local Combat = require(script:WaitForChild("Combat"))
local Money = require(script:WaitForChild("Money"))
local Police = require(script:WaitForChild("Police"))

-- Подсистемы стартуют независимо: сбой одной не должен оставлять пустой мир
local cityOk, cityErr = pcall(function()
	City.Build()
end)
if not cityOk then
	warn("[Server] City.Build error: " .. tostring(cityErr))
end

local npcOk, npcErr = pcall(function()
	NPC.Start()
end)
if not npcOk then
	warn("[Server] NPC.Start error: " .. tostring(npcErr))
end

local depotOk, depotErr = pcall(function()
	TaxiDepot.Start()
end)
if not depotOk then
	warn("[Server] TaxiDepot.Start error: " .. tostring(depotErr))
end

local jobOk, jobErr = pcall(function()
	TaxiJob.Start()
end)
if not jobOk then
	warn("[Server] TaxiJob.Start error: " .. tostring(jobErr))
end

local sideOk, sideErr = pcall(function()
	SideJobs.Start()
end)
if not sideOk then
	warn("[Server] SideJobs.Start error: " .. tostring(sideErr))
end

local moneyOk, moneyErr = pcall(function()
	Money.Start()
end)
if not moneyOk then
	warn("[Server] Money.Start error: " .. tostring(moneyErr))
end

local policeOk, policeErr = pcall(function()
	Police.Start()
end)
if not policeOk then
	warn("[Server] Police.Start error: " .. tostring(policeErr))
end

local combatOk, combatErr = pcall(function()
	Combat.Start()
end)
if not combatOk then
	warn("[Server] Combat.Start error: " .. tostring(combatErr))
end

-- Статус сборки — только в Studio, игроку его не показываем.
if RunService:IsStudio() then
-- === СТАТУС-ТАБЛО У СПАВНА: видно в игре, что загрузилось ===
local statusLines: { string } = { "СТАТУС СБОРКИ МИРА" }

if cityOk then
	local errors = City.Errors or {}
	if #errors == 0 then
		table.insert(statusLines, "Город: OK (все 18 систем)")
	else
		table.insert(statusLines, "Город: частично, сбоев " .. #errors)
		for i, e in errors do
			if i <= 3 then
				table.insert(statusLines, "  " .. e)
			end
		end
	end
else
	table.insert(statusLines, "Город: ОШИБКА " .. tostring(cityErr))
end

if cityOk then
	local london = workspace:FindFirstChild("London")
	local count = 0
	if london then
		for _, inst in london:GetDescendants() do
			if inst:IsA("BasePart") then
				count += 1
			end
		end
	end
	table.insert(statusLines, "Деталей города: " .. count)
end

if npcOk then
	local npcFolder = workspace:FindFirstChild("NPC")
	table.insert(statusLines, "NPC/живность: " .. (npcFolder and #npcFolder:GetChildren() or 0))
	if NPC.LastError then
		table.insert(statusLines, "NPC R15 сбой (R6 запасной): " .. NPC.LastError:sub(1, 90))
	end
else
	table.insert(statusLines, "NPC: ОШИБКА " .. tostring(npcErr))
end

table.insert(statusLines, "Таксопарк: " .. (depotOk and "OK" or ("ОШИБКА " .. tostring(depotErr))))
table.insert(statusLines, "Смена: " .. (jobOk and "OK" or ("ОШИБКА " .. tostring(jobErr))))
table.insert(statusLines, "Найм: меню у стойки депо, выбор машины")

do
	local board = Instance.new("Part")
	board.Size = Vector3.new(20, 11, 1)
	board.CFrame = CFrame.new(36, 8, -333) * CFrame.Angles(0, math.pi, 0) -- лицом к спавну
	board.Anchored = true
	board.Color = Color3.fromRGB(20, 22, 28)
	board.Material = Enum.Material.SmoothPlastic
	board.CanTouch = false

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50

	local list = Instance.new("Frame")
	list.Size = UDim2.fromScale(0.92, 0.9)
	list.Position = UDim2.fromScale(0.04, 0.05)
	list.BackgroundTransparency = 1
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 14)
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	layout.Parent = list
	list.Parent = gui

	for i, line in statusLines do
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 0, i == 1 and 90 or 44)
		label.BackgroundTransparency = 1
		label.Text = line
		label.TextScaled = true
		label.Font = i == 1 and Enum.Font.GothamBlack or Enum.Font.GothamBold
		label.TextColor3 = (i == 1 and Color3.fromRGB(250, 200, 60))
			or (line:find("ОШИБКА") and Color3.fromRGB(255, 120, 120) or Color3.fromRGB(230, 232, 236))
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Parent = list
	end

	-- Живая строка проверки ходьбы NPC (обновится сама через 12 секунд)
	local walkLabel = Instance.new("TextLabel")
	walkLabel.Size = UDim2.new(1, 0, 0, 44)
	walkLabel.BackgroundTransparency = 1
	walkLabel.Text = "NPC ходят: проверка..."
	walkLabel.TextScaled = true
	walkLabel.Font = Enum.Font.GothamBold
	walkLabel.TextColor3 = Color3.fromRGB(230, 232, 236)
	walkLabel.TextXAlignment = Enum.TextXAlignment.Left
	walkLabel.Parent = list

	task.delay(12, function()
		local okStats, moving, total = pcall(NPC.WalkingStats)
		if okStats then
			walkLabel.Text = ("NPC ходят: %d из %d"):format(moving, total)
			walkLabel.TextColor3 = (moving > 0) and Color3.fromRGB(120, 220, 130) or Color3.fromRGB(255, 120, 120)
		else
			walkLabel.Text = "NPC ходят: стат. ошибка"
			walkLabel.TextColor3 = Color3.fromRGB(255, 120, 120)
		end
	end)

	-- Дублируем статус в игровой чат
	task.delay(14, function()
		local TextChatService = game:GetService("TextChatService")
		local channels = TextChatService:FindFirstChild("TextChannels")
		local channel = channels and channels:FindFirstChild("RBXGeneral")
		if not channel then
			return
		end
		local okStats, moving, total = pcall(NPC.WalkingStats)
		local london = workspace:FindFirstChild("London")
		local parts = 0
		if london then
			for _, inst in london:GetDescendants() do
				if inst:IsA("BasePart") then
					parts += 1
				end
			end
		end
		local errText = NPC.LastError and (" | R15 сбой: " .. NPC.LastError:sub(1, 60)) or ""
		local msg = ("СИСТЕМА: город %d деталей | NPC ходят %s/%s%s"):format(
			parts,
			tostring(okStats and moving or "?"),
			tostring(okStats and total or "?"),
			errText
		)
		pcall(function()
			channel:DisplaySystemMessage(msg)
		end)
	end)

	gui.Parent = board
	board.Parent = workspace
end
end

print(
	("[Server] %s v%s — город, NPC и таксопарк готовы"):format(
		Shared.Config.Game.Name,
		Shared.Config.Game.Version
	)
)
