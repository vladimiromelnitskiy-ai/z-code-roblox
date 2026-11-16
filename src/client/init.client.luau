--!strict
-- Client entry point (StarterPlayerScripts.Client)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage:WaitForChild("Shared"))

print(("[Client] %s v%s started"):format(Shared.Config.Game.Name, Shared.Config.Game.Version))
