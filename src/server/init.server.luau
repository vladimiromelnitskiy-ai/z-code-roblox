--!strict
-- Server entry point (ServerScriptService.Server)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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

local City = require(script:WaitForChild("City"))
local NPC = require(script:WaitForChild("NPC"))
local TaxiDepot = require(script:WaitForChild("TaxiDepot"))

-- Подсистемы стартуют независимо: сбой одной не должен оставлять пустой мир
local ok, err = pcall(function()
	City.Build()
end)
if not ok then
	warn("[Server] City.Build error: " .. tostring(err))
end

ok, err = pcall(function()
	NPC.Start()
end)
if not ok then
	warn("[Server] NPC.Start error: " .. tostring(err))
end

ok, err = pcall(function()
	TaxiDepot.Start()
end)
if not ok then
	warn("[Server] TaxiDepot.Start error: " .. tostring(err))
end

print(
	("[Server] %s v%s — город, NPC и таксопарк готовы"):format(
		Shared.Config.Game.Name,
		Shared.Config.Game.Version
	)
)
