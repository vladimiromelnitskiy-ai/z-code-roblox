-- Удар кулаком: короткий импульс по незакреплённым машинам, бакам и людям.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Police = require(script.Parent:WaitForChild("Police"))

local Combat = {}

local lastSwing: { [Player]: number } = {}

function Combat.Start()
	local function arm(player: Player)
		if typeof(player:GetAttribute("Weapons")) ~= "string" then
			player:SetAttribute("Weapons", "punch")
		end
	end
	Players.PlayerAdded:Connect(arm)
	for _, player in Players:GetPlayers() do
		arm(player)
	end

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local punch = remotes:WaitForChild("Punch")
	if not punch:IsA("RemoteEvent") then
		return
	end

	punch.OnServerEvent:Connect(function(player)
		local now = os.clock()
		if lastSwing[player] and now - lastSwing[player] < 0.45 then
			return
		end
		lastSwing[player] = now
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not character or not root or not root:IsA("BasePart") then
			return
		end
		local look = root.CFrame.LookVector
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character }
		local hits = workspace:GetPartBoundsInBox(root.CFrame * CFrame.new(0, 0.5, -3.2), Vector3.new(4.5, 4, 3.5), params)
		local pushed: { [BasePart]: boolean } = {}
		local starred = false
		for _, hit in hits do
			local model = hit:FindFirstAncestorOfClass("Model")
			local victim = model and model:FindFirstChildOfClass("Humanoid")
			if victim and model ~= character and not starred then
				starred = true
				Police.star(player)
			end
			local assembly = hit.AssemblyRootPart or hit
			if assembly and not pushed[assembly] and not assembly.Anchored then
				pushed[assembly] = true
				local mass = math.clamp(assembly.AssemblyMass, 1, 50)
				local model = assembly:FindFirstAncestorOfClass("Model")
				local humanoid = model and model:FindFirstChildOfClass("Humanoid")
				if humanoid then
					humanoid:ChangeState(Enum.HumanoidStateType.Physics)
					task.delay(0.7, function()
						if humanoid.Parent then
							humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
						end
					end)
				end
				assembly:ApplyImpulse((look * 16 + Vector3.yAxis * 5) * mass)
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastSwing[player] = nil
	end)
end

return Combat
