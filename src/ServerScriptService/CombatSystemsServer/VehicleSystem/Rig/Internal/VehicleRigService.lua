--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local TurretRigFacade = require(ServerScriptService.CombatSystemsServer.TurretSystem.Rig.TurretRigFacade)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)

-- IMPORTS INTERNAL
local AutoRigService = require(script.Parent.AutoRigService)
local PromptRigService = require(script.Parent.PromptRigService)
local SoundRigService = require(script.Parent.SoundRigService)
local VehicleRigEvents = require(script.Parent.Parent.Events.VehicleRigEvents)
local WheelRigService = require(script.Parent.Common.WheelRigService)

-- FINALS
local log: Logger.SelfObject = Logger.new("VehicleRigService")

-- PUBLIC API
function module.rigVehicles(instance: Instance)
	local vehicles: { VehicleFacade.VehicleInfo } = VehicleFacade.findDescendantVehicles(instance)
	for _, info in ipairs(vehicles) do
		module.rigVehicle(info)
	end
end

function module.rigVehicle(vehicleInfo: VehicleFacade.VehicleInfoNotRigged): VehicleFacade.VehicleInfo
	local vehicle = vehicleInfo.VehicleModel
	log:debug("Rigging vehicle {}", vehicle.Name)

	AutoRigService.rig(vehicleInfo)
	TurretRigFacade.promptTurrets(vehicle)

	local info: VehicleFacade.VehicleInfo = VehicleFacade.parseVehicleInfo(vehicle)
	PromptRigService.rig(info)
	SoundRigService.rig(info)

	info.DriverSeat.HeadsUpDisplay = false
	VehicleRigEvents.VehicleRigged:fire(info)
	return info
end

module.findWheels = WheelRigService.findWheels

return module
