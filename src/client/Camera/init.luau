-- Обычная камера от третьего лица: мышь крутит обзор сама,
-- плечо только смещает точку, не перехватывая ввод.

local Players = game:GetService("Players")

local Camera = {}

local SHOULDER = Vector3.new(1.6, 0.5, 0)
local DRIVING = Vector3.new(0.6, 1.4, 0)

local function apply(humanoid: Humanoid)
	humanoid.CameraOffset = SHOULDER
	humanoid.AutoRotate = true
end

function Camera.start()
	local player = Players.LocalPlayer
	player.CameraMode = Enum.CameraMode.Classic
	player.CameraMinZoomDistance = 6
	player.CameraMaxZoomDistance = 22

	local function onCharacter(character: Model)
		local humanoid = character:WaitForChild("Humanoid")
		if humanoid:IsA("Humanoid") then
			apply(humanoid)
			humanoid.Seated:Connect(function(active)
				humanoid.CameraOffset = if active then DRIVING else SHOULDER
			end)
		end
		local camera = workspace.CurrentCamera
		if camera and player:GetAttribute("Signing") ~= true then
			camera.CameraType = Enum.CameraType.Custom
		end
	end

	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end

return Camera
