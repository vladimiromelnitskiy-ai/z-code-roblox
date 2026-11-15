--!strict
-- Server entry point (ServerScriptService.Server)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage:WaitForChild("Shared"))
local City = require(script:WaitForChild("City"))

City.Build()

print(("[Server] %s v%s — город построен"):format(Shared.Config.Game.Name, Shared.Config.Game.Version))
