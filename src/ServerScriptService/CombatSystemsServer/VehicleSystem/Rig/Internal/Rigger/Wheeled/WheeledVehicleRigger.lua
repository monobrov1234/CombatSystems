--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VehicleFacade = require(ReplicatedStorage.CombatSystemsShared.VehicleSystem.VehicleFacade)

-- IMPORTS INTERNAL
local Common = script.Parent.Parent.Parent.Common
local ChassisRigService = require(Common.ChassisRigService)
local CommonWheelRigService = require(Common.WheelRigService)
local SuspensionRigService = require(Common.SuspensionRigService)
local WheelRigService = require(script.Parent.WheelRigService)

-- PUBLIC API
function module.rig(vehicleInfo: VehicleFacade.VehicleInfoNotRigged, chassis: BasePart)
	local vehicle = vehicleInfo.VehicleModel
	local config = vehicleInfo.VehicleConfig
	local container = vehicle:FindFirstChild("Wheels")
	assert(container, vehicle.Name .. " is missing Wheels")

	local wheels = CommonWheelRigService.findWheels(vehicle)
	local steering = WheelRigService.collectSteering(wheels, container)
	local mounts = CommonWheelRigService.collectMounts(chassis, wheels)
	local mass = ChassisRigService.getChassisMass(config)
	local centerOfMassOffset, springs = SuspensionRigService.calculateSuspension(config.SuspensionConfig, mounts, mass, workspace.Gravity)

	local chassisMass = ChassisRigService.rigChassis(vehicle, chassis, config, centerOfMassOffset, container)
	local wheelMass = CommonWheelRigService.prepareWheels(container, wheels, config.WheelConfig.PhysicalProperties)

	local force = config.MovementConfig.TorqueMultiplier * (chassisMass + wheelMass)
	local attachments = CommonWheelRigService.attachWheels(chassis, wheels, springs, force)
	WheelRigService.setupSteering(attachments, steering)
end

return module
