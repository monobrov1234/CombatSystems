--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local DestructibleObjectConfig = require(CombatSystemsShared.MunitionSystem.DestructibleObjectConfig)
local TurretRigFacade = require(ServerScriptService.CombatSystemsServer.TurretSystem.Rig.TurretRigFacade)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)

-- IMPORTS INTERNAL
local TrackedVehicleRigger = require(script.Parent.Rigger.Tracked.TrackedVehicleRigger)
local WheeledVehicleRigger = require(script.Parent.Rigger.Wheeled.WheeledVehicleRigger)

-- TYPES
type VehicleRigger = {
	rig: (VehicleFacade.VehicleInfoNotRigged, BasePart) -> (),
}

-- FINALS
local riggers: { [string]: VehicleRigger } = {
	Normal = WheeledVehicleRigger,
	Tracked = TrackedVehicleRigger,
}

-- PUBLIC API
function module.rig(vehicleInfo: VehicleFacade.VehicleInfoNotRigged)
	local vehicle = vehicleInfo.VehicleModel
	local config = vehicleInfo.VehicleConfig
	local chassis = vehicle.PrimaryPart
	assert(chassis, "Vehicle primary part not found")

	if config.PhysicalConfig.AutoRig then
		local rigger = riggers[config.ConfigType]
		assert(rigger, "Unsupported vehicle type: " .. config.ConfigType)
		rigger.rig(vehicleInfo, chassis)

		if not vehicle:HasTag(DestructibleObjectConfig.Tag) then vehicle:AddTag(DestructibleObjectConfig.Tag) end

		if not vehicle:GetAttribute(DestructibleObjectConfig.MaxHealthAttribute) then
			vehicle:SetAttribute(DestructibleObjectConfig.MaxHealthAttribute, config.MaxHealth)
		end

		if not vehicle:GetAttribute(DestructibleObjectConfig.HealthAttribute) then
			vehicle:SetAttribute(DestructibleObjectConfig.HealthAttribute, config.MaxHealth)
		end
	end

	if config.PhysicalConfig.AutoRigTurrets then
		TurretRigFacade.rigTurrets(vehicle)
	end
end

return module
