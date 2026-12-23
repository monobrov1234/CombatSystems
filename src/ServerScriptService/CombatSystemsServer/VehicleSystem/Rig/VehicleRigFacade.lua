--!strict

local module = {}

-- IMPORTS INTERNAL
local VehicleRigService = require(script.Parent.Internal.VehicleRigService)

-- PUBLIC API
module.rigVehicles = VehicleRigService.rigVehicles
module.rigVehicle = VehicleRigService.rigVehicle
module.findWheels = VehicleRigService.findWheels

return module
