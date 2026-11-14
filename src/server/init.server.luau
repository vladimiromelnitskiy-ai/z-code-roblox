--!strict
-- Server entry point (ServerScriptService.Server)

local Shared = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"))

print(("[Server] %s v%s started"):format(Shared.Config.Name, Shared.Config.Version))
