--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local DestructibleFacade = require(CombatSystemsShared.MunitionSystem.Destructible.DestructibleFacade)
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
	local dObject: DestructibleFacade.SelfObject? = DestructibleFacade.fromInstanceChild(hit.Hit)
	if not dObject then return true end

	if not config.CanDamageFriendly and shooterTeam then
		local objectAncestor: Instance = dObject.object
		local ancestor: Instance? = dObject.object
		while ancestor do
			ancestor = ancestor.Parent
			if ancestor and DestructibleFacade.validateObject(ancestor) then
				objectAncestor = ancestor
			end
		end

		if objectAncestor:IsA("Model") and VehicleFacade.validateVehicle(objectAncestor) and VehicleFacade.isVehicleFriendly(objectAncestor, shooterTeam) then
			return false
		end
	end

	return true
end

function module.calculateDirectDamage(ray: MunitionRayInfo.Common, hit: MunitionRayHitInfo.CommonFull, config: MunitionFacade.DefaultType): number?
	local dObject: DestructibleFacade.SelfObject? = DestructibleFacade.fromInstanceChild(hit.Hit)
	if not dObject then return nil end

	local totalDamage: number = DestructibleFacade.getDamageForPart(config, hit.Hit)
	if config.EnableDropoff then
		totalDamage = MunitionFacade.calculateDropoff(
			totalDamage,
			(ray.InitOriginPos - hit.HitPos).Magnitude,
			config.DropoffConfig.DropoffStartDistance,
			config.DropoffConfig.DropoffEndDistance
		)
	end

	return totalDamage
end

return module
