-- Одна звезда, если игрок сбил или ударил человека. Сама гаснет.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Police = {}

local STAR_SECONDS = 40
local started = false

function Police.star(player: Player)
	player:SetAttribute("Wanted", 1)
	player:SetAttribute("WantedUntil", os.clock() + STAR_SECONDS)
end

function Police.Start()
	if started then
		return
	end
	started = true
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.5 then
			return
		end
		acc = 0
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			local untilAt = player:GetAttribute("WantedUntil")
			if typeof(untilAt) == "number" and now >= untilAt and player:GetAttribute("Wanted") ~= 0 then
				player:SetAttribute("Wanted", 0)
			end
		end
	end)
end

return Police
