--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local MunitionFacade = require(CombatSystemsShared.MunitionSystem.MunitionFacade)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionRayInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayInfo)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)

-- IMPORTS INTERNAL
local SharedDamageService = require(script.Parent.Parent.SharedDamageService)

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	scope.add(SharedDamageService.registerDamageHandler(module))
end

function module.canDamageHit(shooter: Player?, shooterTeam: Team?, hit: MunitionRayHitInfo.CommonFull, config: MunitionFacade.DefaultType): boolean
	local character: Model? = hit.Hit:FindFirstAncestorOfClass("Model")
	if not character then return true end
	local humanoid: Humanoid? = funcs.verifyCharacterHumanoid(character)
	if not humanoid then return true end
	local targetPlayer: Player? = Players:GetPlayerFromCharacter(character)
	if not targetPlayer then return true end

	if not config.CanDamageSelf then
		if targetPlayer == shooter then return false end
	end

	if not config.CanDamageFriendly and targetPlayer ~= shooter and shooterTeam then
		if shooterTeam == targetPlayer.Team then return false end
	end

	local vehicle: VehicleFacade.VehicleInfo? = VehicleFacade.findPlayerCurrentVehicle(targetPlayer)
	if vehicle then
		if vehicle.VehicleConfig.ProtectedDriver then
			if humanoid.SeatPart == vehicle.DriverSeat then return false end
		end

		if vehicle.VehicleConfig.ProtectedPassenger then
			if humanoid.SeatPart ~= vehicle.DriverSeat then return false end
		end
	end

	return true
end

function module.calculateDirectDamage(ray: MunitionRayInfo.Common, hit: MunitionRayHitInfo.CommonFull, config: MunitionFacade.DefaultType): number?
	local character: Model? = hit.Hit:FindFirstAncestorOfClass("Model")
	if not character then return nil end
	local humanoid: Humanoid? = funcs.verifyCharacterHumanoid(character)
	if not humanoid then return nil end

	local totalDamage = config.HumanoidDamage
	if config.EnableDropoff then
		totalDamage = MunitionFacade.calculateDropoff(
			totalDamage,
			(ray.InitOriginPos - hit.HitPos).Magnitude,
			config.DropoffConfig.DropoffStartDistance,
			config.DropoffConfig.DropoffEndDistance
		)
	end

	if hit.Hit.Name == "Head" then
		totalDamage *= config.HeadshotMultiplier
	end

	return totalDamage
end

-- INTERNAL FUNCTIONS
function funcs.verifyCharacterHumanoid(character: Model): Humanoid?
	local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return nil end

	if humanoid.Health == 0 then
		return nil -- invalid dead humanoid
	else return humanoid end
end

return module
