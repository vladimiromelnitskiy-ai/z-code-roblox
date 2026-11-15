--!strict
-- Client entry point (StarterPlayerScripts.Client)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = require(ReplicatedStorage:WaitForChild("Shared"))

local HiringCutscene = require(script:WaitForChild("HiringCutscene"))
HiringCutscene.start()

print(("[Client] %s v%s started"):format(Shared.Config.Game.Name, Shared.Config.Game.Version))
