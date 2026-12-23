--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VehicleFacade = require(ReplicatedStorage.CombatSystemsShared.VehicleSystem.VehicleFacade)

-- IMPORTS INTERNAL
local VehicleViewEvents = require(script.Parent.Parent.Events.VehicleViewEvents)

-- STATE
local vehicleInfo: VehicleFacade.VehicleInfo?

-- PUBLIC API
function module.setVehicleView(info: VehicleFacade.VehicleInfo?)
	if not info then
		funcs.clearVehicleView()
		return
	end
	vehicleInfo = info
	VehicleViewEvents.VehicleViewSet:fire(info)
end

function module.getCurrentVehicleInfo(): VehicleFacade.VehicleInfo?
	return vehicleInfo
end

-- INTERNAL FUNCTIONS
function funcs.clearVehicleView()
	vehicleInfo = nil
	VehicleViewEvents.VehicleViewCleared:fire()
end

return module
