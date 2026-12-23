--!strict

local module = {}

-- IMPORTS INTERNAL
local VehicleSpawnService = require(script.Parent.Internal.VehicleSpawnService)

-- PUBLIC API
module.requestSpawn = VehicleSpawnService.requestSpawn

return module
