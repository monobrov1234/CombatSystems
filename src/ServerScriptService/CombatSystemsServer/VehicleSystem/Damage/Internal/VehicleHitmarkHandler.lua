--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local DObjectHitEvents = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Destructible.Events.DObjectHitEvents)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionServerFacade = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)

-- FINALS
local log: Logger.SelfObject = Logger.new("VehicleHitmarkHandler")

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(DObjectHitEvents.ObjectHit, funcs.handleHit)
end

-- INTERNAL FUNCTIONS
function funcs.handleHit(ray: MunitionServerFacade.RayInfo, rayHit: MunitionRayHitInfo.CommonFull, objectHit: DObjectHitEvents.ObjectHitInfo)
	if objectHit.Damage == 0 and (objectHit.Armor.ArmorType == "NoArmor" or "BulletProofArmor") then return end

	local vehicle = objectHit.Object.object :: Instance
	if not vehicle:IsA("Model") then return end
	if not VehicleFacade.validateVehicle(vehicle) then return end

	local driverSeat = vehicle:FindFirstChildOfClass("VehicleSeat")
	assert(driverSeat)

	log:debug("Direction indicator called for {}", driverSeat.Occupant)
end

return module
