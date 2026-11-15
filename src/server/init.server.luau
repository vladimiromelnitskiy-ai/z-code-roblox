--!strict
-- Server entry point (ServerScriptService.Server)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage:WaitForChild("Shared"))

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

City.Build()
NPC.Start()
TaxiDepot.Start()

print(
	("[Server] %s v%s — город, NPC и таксопарк готовы"):format(
		Shared.Config.Game.Name,
		Shared.Config.Game.Version
	)
)
