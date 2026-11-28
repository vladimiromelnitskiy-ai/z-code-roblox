-- Кулак сверху экрана: безоружный слот, как слот оружия.
-- Клик по значку листает слоты, если они есть. F бьёт текущим.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Fist = {}

local PUNCH_R15 = "rbxassetid://522635514"
local PUNCH_R6 = "rbxassetid://204062532"

local function readSlots(player: Player): { string }
	local raw = player:GetAttribute("Weapons")
	local slots = {}
	if typeof(raw) == "string" then
		for name in string.gmatch(raw, "[^,]+") do
			local trimmed = string.gsub(name, "^%s+", "")
			trimmed = string.gsub(trimmed, "%s+$", "")
			if trimmed ~= "" then
				table.insert(slots, trimmed)
			end
		end
	end
	if #slots == 0 or slots[1] ~= "punch" then
		table.insert(slots, 1, "punch")
	end
	return slots
end

function Fist.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
	local punch = remotes and remotes:WaitForChild("Punch", 10)
	if not (punch and punch:IsA("RemoteEvent")) then
		return
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "WeaponSlot"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 20
	gui.Parent = playerGui

	local button = Instance.new("TextButton")
	button.Size = UDim2.fromOffset(64, 64)
	button.Position = UDim2.new(0.5, 0, 0, 18)
	button.AnchorPoint = Vector2.new(0.5, 0)
	button.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
	button.Text = "✊"
	button.TextSize = 34
	button.Font = Enum.Font.GothamBold
	button.TextColor3 = Color3.fromRGB(245, 236, 214)
	button.AutoButtonColor = true
	button.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(232, 196, 120)
	stroke.Thickness = 2
	stroke.Parent = button

	local caption = Instance.new("TextLabel")
	caption.Size = UDim2.fromOffset(140, 22)
	caption.Position = UDim2.new(0.5, 0, 0, 86)
	caption.AnchorPoint = Vector2.new(0.5, 0)
	caption.BackgroundTransparency = 1
	caption.Text = "кулак"
	caption.TextColor3 = Color3.fromRGB(245, 236, 214)
	caption.TextSize = 16
	caption.Font = Enum.Font.GothamMedium
	caption.Parent = gui

	local slotIndex = 1
	local slots = readSlots(player)
	local busy = false

	local function show()
		local name = slots[slotIndex] or "punch"
		if name == "punch" then
			button.Text = "✊"
			caption.Text = string.format("кулак  %d/%d", slotIndex, #slots)
		else
			button.Text = string.upper(string.sub(name, 1, 1))
			caption.Text = string.format("%s  %d/%d", name, slotIndex, #slots)
		end
	end

	local function attack()
		if busy then
			return
		end
		local name = slots[slotIndex] or "punch"
		if name ~= "punch" then
			caption.Text = name .. " — пока только кулак"
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			return
		end
		busy = true
		local id = if character and character:FindFirstChild("UpperTorso") then PUNCH_R15 else PUNCH_R6
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			animator = Instance.new("Animator")
			animator.Parent = humanoid
		end
		local anim = Instance.new("Animation")
		anim.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(anim)
		end)
		if ok and track then
			track.Priority = Enum.AnimationPriority.Action
			track:Play(0.05, 1, 1.15)
		end
		punch:FireServer()
		task.delay(0.45, function()
			busy = false
			show()
		end)
	end

	local function cycle()
		slots = readSlots(player)
		slotIndex = slotIndex % #slots + 1
		show()
	end

	button.MouseButton1Click:Connect(function()
		slots = readSlots(player)
		if #slots > 1 then
			cycle()
		else
			attack()
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.F then
			attack()
		elseif input.KeyCode == Enum.KeyCode.Q then
			cycle()
		end
	end)

	player:GetAttributeChangedSignal("Weapons"):Connect(function()
		slots = readSlots(player)
		slotIndex = math.clamp(slotIndex, 1, #slots)
		show()
	end)

	show()
end

return Fist
