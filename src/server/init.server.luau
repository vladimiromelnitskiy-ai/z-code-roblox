--!strict
-- Server entry point (ServerScriptService.Server)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage:WaitForChild("Shared"))

-- Быстрый респавн вместо пяти секунд ожидания
Players.RespawnTime = 2

local City = require(script:WaitForChild("City"))
local NPC = require(script:WaitForChild("NPC"))
local TaxiDepot = require(script:WaitForChild("TaxiDepot"))

City.Build()
NPC.Start()
TaxiDepot.Start()

print(
	("[Server] %s v%s — город, NPC и таксопарк готовы"):format(
		Shared.Config.Game.Name,
		Shared.Config.Game.Version
	)
)
