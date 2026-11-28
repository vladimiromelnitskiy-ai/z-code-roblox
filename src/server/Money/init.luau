-- Один кошелёк на сессию. Смена, побочные заказы и респавн его не обнуляют.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Money = {}

function Money.ensure(player: Player)
	if typeof(player:GetAttribute("Money")) ~= "number" then
		player:SetAttribute("Money", Config.Economy.StartMoney)
	end
end

function Money.trySpend(player: Player, amount: number): boolean
	Money.ensure(player)
	local current = player:GetAttribute("Money")
	local balance = if typeof(current) == "number" then current else 0
	if balance < amount then
		return false
	end
	player:SetAttribute("Money", balance - amount)
	return true
end

function Money.add(player: Player, amount: number)
	Money.ensure(player)
	local current = player:GetAttribute("Money")
	local balance = if typeof(current) == "number" then current else 0
	player:SetAttribute("Money", balance + amount)
end

function Money.Start()
	local function arm(player: Player)
		Money.ensure(player)
		player.CharacterAdded:Connect(function()
			Money.ensure(player)
		end)
	end
	Players.PlayerAdded:Connect(arm)
	for _, player in Players:GetPlayers() do
		arm(player)
	end
end

return Money
