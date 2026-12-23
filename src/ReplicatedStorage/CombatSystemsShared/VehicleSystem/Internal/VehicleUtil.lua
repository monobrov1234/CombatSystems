--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DestructibleFacade = require(ReplicatedStorage.CombatSystemsShared.MunitionSystem.Destructible.DestructibleFacade)
local DestructibleObjectConfig = require(ReplicatedStorage.CombatSystemsShared.MunitionSystem.DestructibleObjectConfig)

-- IMPORTS INTERNAL
local VehicleConfigService = require(script.Parent.VehicleConfigService)
local VehicleSystemConfig = require(script.Parent.Parent.VehicleSystemConfig)

-- TYPES
export type VehicleInfoNotRigged = {
	VehicleModel: Model,
	DriverSeat: VehicleSeat,
	VehicleConfig: VehicleConfigService.DefaultType,
	SystemParts: Model,
	EnginePart: BasePart,
	DismountPart: BasePart,
	Camera: BasePart?,
}
export type VehicleInfo = VehicleInfoNotRigged & {
	VehicleObject: DestructibleFacade.SelfObject,
}

-- PUBLIC API
function module.validateVehicle(vehicleModel: Model): boolean
	return vehicleModel:HasTag(VehicleSystemConfig.Tag) and DestructibleFacade.validateObject(vehicleModel)
end

function module.validatePassengerSeat(seat: Seat): boolean
	return seat:HasTag(VehicleSystemConfig.PassengerSeatTag)
end

function module.parseVehicleInfo(vehicleModel: Model): VehicleInfo
	local vehicleInfo: VehicleInfoNotRigged = module.parseVehicleInfoNonRig(vehicleModel)

	local vehicleObject: DestructibleFacade.SelfObject? = DestructibleFacade.fromInstance(vehicleModel)
	assert(vehicleObject, "Vehicle is not a destructible object")

	return {
		VehicleModel = vehicleInfo.VehicleModel,
		DriverSeat = vehicleInfo.DriverSeat,
		VehicleObject = vehicleObject,
		VehicleConfig = vehicleInfo.VehicleConfig,
		SystemParts = vehicleInfo.SystemParts,
		EnginePart = vehicleInfo.EnginePart,
		DismountPart = vehicleInfo.DismountPart,
		Camera = vehicleInfo.Camera,
	}
end

function module.parseVehicleInfoNonRig(vehicleModel: Model): VehicleInfoNotRigged
	local driverSeat = vehicleModel:FindFirstChildOfClass("VehicleSeat")
	assert(driverSeat, "Vehicle doesn't have driver seat")

	local config = VehicleConfigService.getConfig(vehicleModel)
	assert(config, "Vehicle doesn't have config")

	local systemParts = vehicleModel:FindFirstChild("SystemParts") :: Model?
	assert(systemParts and systemParts:IsA("Model"), "Vehicle doesn't have SystemParts")

	local enginePart = systemParts:FindFirstChild("Engine") :: BasePart?
	assert(enginePart and enginePart:IsA("BasePart"), "Vehicle doesn't have Engine part")

	local dismountPart = vehicleModel:FindFirstChild("DismountPart") :: BasePart?
	assert(dismountPart and dismountPart:IsA("BasePart"), "Vehicle doesn't have DismountPart")

	local camera = vehicleModel:FindFirstChild("Camera") :: BasePart?
	assert(not camera or camera:IsA("BasePart"), "Vehicle camera part is not a BasePart")

	return {
		VehicleModel = vehicleModel,
		DriverSeat = driverSeat,
		VehicleConfig = config,
		SystemParts = systemParts,
		EnginePart = enginePart,
		DismountPart = dismountPart,
		Camera = camera,
	}
end

function module.isVehicleFriendly(vehicleModel: Model, team: Team): boolean
	local vehicleTeam = vehicleModel:GetAttribute(VehicleSystemConfig.TeamAttribute) :: string?
	return team.Name == vehicleTeam
end

function module.findPlayerCurrentVehicle(player: Player): VehicleInfo?
	local character: Model? = player.Character
	if not character then return nil end
	local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return nil end

	local seat = humanoid.SeatPart
	if not seat then return nil end

	local currentAncestor: Instance? = seat.Parent
	if not currentAncestor then return nil end
	while currentAncestor do
		if currentAncestor:IsA("Model") and module.validateVehicle(currentAncestor) and currentAncestor:HasTag(DestructibleObjectConfig.Tag) then break end
		currentAncestor = currentAncestor.Parent
	end

	local vehicleModel = currentAncestor :: Model
	if not vehicleModel then return nil end

	return module.parseVehicleInfo(vehicleModel)
end

function module.findDescendantVehicles(instance: Instance): { VehicleInfo }
	local found = {} :: { VehicleInfo }
	for _, descendant: Instance in ipairs(instance:GetDescendants()) do
		if descendant:IsA("Model") and module.validateVehicle(descendant) then table.insert(found, module.parseVehicleInfo(descendant)) end
	end
	return found
end

function module.findVehiclePassengerSeats(vehicle: Model): { Seat }
	local passengerSeats = {} :: { Seat }
	for _, descendant: Instance in ipairs(vehicle:GetDescendants()) do
		if descendant:IsA("Seat") and module.validatePassengerSeat(descendant) then table.insert(passengerSeats, descendant :: Seat) end
	end
	return passengerSeats
end

return module
