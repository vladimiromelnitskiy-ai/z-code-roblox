-- Короткие поручения: подошёл к NPC, нажал E, отнёс вещь, нажал E, получил оплату.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Money = require(script.Parent:WaitForChild("Money"))
local NPC = require(script.Parent:WaitForChild("NPC"))

local SideJobs = {}

type Active = {
	id: string,
	pay: number,
	doneText: string,
}

local active: { [Player]: Active } = {}

local function taxiBusy(player: Player): boolean
	local phase = player:GetAttribute("JobPhase")
	return phase == "pickup" or phase == "dropoff"
end

local function addMoney(player: Player, amount: number)
	Money.add(player, amount)
end

function SideJobs.Start()
	for _, job in Config.SideJobs do
		local rig, humanoid = NPC.makeHuman(job.Giver, math.rad(job.Yaw))
		rig.Name = "SideJob"
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
		humanoid.JumpHeight = 0
		NPC.playIdle(humanoid)
		for _, part in rig:GetDescendants() do
			if part:IsA("BasePart") then
				local solid = part.Name == "UpperTorso" or part.Name == "LowerTorso" or part.Name == "Torso"
				part.CanCollide = solid
				part.CanTouch = true
			end
		end
		local root = rig:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			root.Anchored = false
		end

		local head = rig:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			local gui = Instance.new("BillboardGui")
			gui.Size = UDim2.fromOffset(160, 36)
			gui.StudsOffset = Vector3.new(0, 2.6, 0)
			gui.AlwaysOnTop = true
			gui.MaxDistance = 180
			gui.Parent = head
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Text = job.Name
			label.TextColor3 = Color3.fromRGB(170, 240, 170)
			label.TextScaled = true
			label.Font = Enum.Font.GothamBold
			label.Parent = gui
		end

		local host = if root and root:IsA("BasePart") then root elseif head and head:IsA("BasePart") then head else nil
		if host then
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Взять"
			prompt.ObjectText = job.Name
			prompt.KeyboardKeyCode = Enum.KeyCode.E
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 10
			prompt.RequiresLineOfSight = false
			prompt.Parent = host
			local offer = job
			prompt.Triggered:Connect(function(player)
				if taxiBusy(player) then
					player:SetAttribute("JobHint", "Сначала довезите пассажира")
					return
				end
				if active[player] then
					player:SetAttribute("JobHint", "Сначала сдайте текущее поручение")
					return
				end
				active[player] = { id = offer.Id, pay = offer.Pay, doneText = offer.Done }
				player:SetAttribute("SideBlip", offer.Target)
				player:SetAttribute("JobHint", offer.Hint)
			end)
		end

		local marker = Instance.new("Part")
		marker.Name = "SideDrop"
		marker.Size = Vector3.new(2, 3, 2)
		marker.Anchored = true
		marker.CanCollide = false
		marker.CanQuery = true
		marker.Transparency = 1
		marker.CFrame = CFrame.new(job.Target + Vector3.new(0, 2, 0))
		marker.Parent = workspace
		local drop = Instance.new("ProximityPrompt")
		drop.ActionText = "Сдать"
		drop.ObjectText = job.Name
		drop.KeyboardKeyCode = Enum.KeyCode.E
		drop.HoldDuration = 0
		drop.MaxActivationDistance = 10
		drop.RequiresLineOfSight = false
		drop.Parent = marker
		local offer = job
		drop.Triggered:Connect(function(player)
			local jobNow = active[player]
			if not jobNow or jobNow.id ~= offer.Id then
				player:SetAttribute("JobHint", "Это поручение ещё не ваше")
				return
			end
			addMoney(player, jobNow.pay)
			active[player] = nil
			player:SetAttribute("SideBlip", nil)
			player:SetAttribute(
				"JobHint",
				string.format("%s +%d %s", jobNow.doneText, jobNow.pay, Config.Economy.CurrencySymbol)
			)
		end)
	end

	Players.PlayerRemoving:Connect(function(player)
		active[player] = nil
	end)
end

return SideJobs
