--!strict

local module = {}

-- IMPORTS
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local DestructibleObjectConfig = require(CombatSystemsShared.MunitionSystem.DestructibleObjectConfig)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local RigUtil = require(ServerScriptService.CombatSystemsServer.Platform.RigUtil)
local TurretRigFacade = require(ServerScriptService.CombatSystemsServer.TurretSystem.Rig.TurretRigFacade)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)
local VehicleSystemConfig = require(CombatSystemsShared.VehicleSystem.VehicleSystemConfig)

-- IMPORTS INTERNAL
local TrackedVehicleRigger = require(script.Parent.Rigger.Tracked.TrackedVehicleRigger)
local VehicleRigEvents = require(script.Parent.Parent.Events.VehicleRigEvents)
local WheelRigService = require(script.Parent.Common.WheelRigService)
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
local log: Logger.SelfObject = Logger.new("VehicleRigService")

-- STATE
local lifetime: ApplicationService.Scope

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	lifetime = scope
	if not PhysicsService:IsCollisionGroupRegistered("Vehicle") then
		PhysicsService:RegisterCollisionGroup("Vehicle")
	end
	if not PhysicsService:IsCollisionGroupRegistered("Wheel") then
		PhysicsService:RegisterCollisionGroup("Wheel")
	end
	PhysicsService:CollisionGroupSetCollidable("Wheel", "Wheel", false)
	PhysicsService:CollisionGroupSetCollidable("Wheel", "Vehicle", false)
end

function module.rigVehicles(instance: Instance)
	local vehicles: { VehicleFacade.VehicleInfo } = VehicleFacade.findDescendantVehicles(instance)
	for _, info in ipairs(vehicles) do
		module.rigVehicle(info)
	end
end

function module.rigVehicle(vehicleInfo: VehicleFacade.VehicleInfoNotRigged): VehicleFacade.VehicleInfo
	local vehicle = vehicleInfo.VehicleModel
	local config = vehicleInfo.VehicleConfig

	log:debug("Rigging vehicle {}", vehicleInfo.VehicleModel.Name)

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
	TurretRigFacade.promptTurrets(vehicle)

	local info: VehicleFacade.VehicleInfo = VehicleFacade.parseVehicleInfo(vehicleInfo.VehicleModel)

	local driverSeat: VehicleSeat = vehicleInfo.DriverSeat
	local passengerSeats: { Seat } = VehicleFacade.findVehiclePassengerSeats(vehicleInfo.VehicleModel)

	local driverPrompt: ProximityPrompt = VehicleSystemConfig.BasePrompt:Clone()
	driverPrompt.ObjectText = info.VehicleModel.Name
	driverPrompt.ActionText = "Drive"
	driverPrompt.RequiresLineOfSight = false
	driverPrompt.HoldDuration = info.VehicleConfig.SeatConfig.DriverPromptHoldDuration
	driverPrompt.MaxActivationDistance = info.VehicleConfig.SeatConfig.DriverPromptDistance
	local promptScope = lifetime.own(driverPrompt)
	promptScope.listen(driverPrompt.Triggered, function(player: Player)
		VehicleRigEvents.DriverPromptTriggered:fire(player, info, driverPrompt)
	end)
	driverPrompt.Parent = driverSeat

	for _, seat: Seat in ipairs(passengerSeats) do
		local passengerPrompt: ProximityPrompt = VehicleSystemConfig.BasePrompt:Clone()
		passengerPrompt.ObjectText = (seat:GetAttribute("SeatName") :: string?) or info.VehicleModel.Name
		passengerPrompt.ActionText = "Sit"
		passengerPrompt.KeyboardKeyCode = Enum.KeyCode.Q
		passengerPrompt.RequiresLineOfSight = false
		passengerPrompt.HoldDuration = info.VehicleConfig.SeatConfig.PassengerPromptHoldDuration
		passengerPrompt.MaxActivationDistance = info.VehicleConfig.SeatConfig.PassengerPromptDistance
		local passengerScope = lifetime.own(passengerPrompt)
		passengerScope.listen(passengerPrompt.Triggered, function(player: Player)
			VehicleRigEvents.PassengerPromptTriggered:fire(player, info, passengerPrompt, seat)
		end)
		passengerPrompt.Parent = seat
	end

	local soundConfig = config.DecorConfig.SoundsConfig
	RigUtil.attachSound(lifetime, "Enter", soundConfig.Enter, vehicleInfo.DriverSeat)
	RigUtil.attachSound(lifetime, "Dismount", soundConfig.Dismount, vehicleInfo.DriverSeat)
	RigUtil.attachSound(lifetime, "EngineIdle", soundConfig.EngineIdle, vehicleInfo.EnginePart)
	RigUtil.attachSound(lifetime, "EngineMove", soundConfig.EngineMove, vehicleInfo.EnginePart)

	info.DriverSeat.HeadsUpDisplay = false
	VehicleRigEvents.VehicleRigged:fire(info)
	return info
end

module.findWheels = WheelRigService.findWheels

return module
