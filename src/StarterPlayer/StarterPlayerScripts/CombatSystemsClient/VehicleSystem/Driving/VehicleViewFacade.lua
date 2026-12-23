--!strict

local module = {}

-- IMPORTS INTERNAL
local VehicleViewController = require(script.Parent.Internal.VehicleViewController)

-- PUBLIC API
module.setVehicleView = VehicleViewController.setVehicleView
module.getCurrentVehicleInfo = VehicleViewController.getCurrentVehicleInfo

return module
