--!strict
-- Shared module (ReplicatedStorage.Shared): доступно и серверу, и клиенту

local Shared = {}

Shared.Config = require(script:WaitForChild("Config"))

return Shared
