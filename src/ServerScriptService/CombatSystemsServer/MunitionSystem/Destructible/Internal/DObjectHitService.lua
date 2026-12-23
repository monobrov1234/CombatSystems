--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local DamageFacade = require(CombatSystemsShared.MunitionSystem.Damage.DamageFacade)
local DestructibleFacade = require(CombatSystemsShared.MunitionSystem.Destructible.DestructibleFacade)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local MunitionFacade = require(CombatSystemsShared.MunitionSystem.MunitionFacade)
local MunitionHitEvents = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Hit.Events.MunitionHitEvents)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionServerFacade = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)
local Signal = require(CombatSystemsShared.Utils.Signal)

-- IMPORTS INTERNAL
local DObjectHitEvents = require(script.Parent.Parent.Events.DObjectHitEvents)

-- ROBLOX OBJECTS
local explosionHitmark: RemoteEvent = CombatSystemsShared.MunitionSystem.Events.ClientFX.ServerToClient.ExplosionHitmark

-- FINALS
local log: Logger.SelfObject = Logger.new("DestructibleObjectService")

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(DObjectHitEvents.ObjectHit, funcs.handleDefaultHit, Signal.Priority.LOW)
	scope.listen(MunitionHitEvents.DirectHit, funcs.handleDirectHit)
	scope.listen(MunitionHitEvents.ExplosionHit, funcs.handleExplosionHit)
end

-- INTERNAL FUNCTIONS
function funcs.handleDefaultHit(ray: MunitionServerFacade.RayInfo, rayHit: MunitionRayHitInfo.CommonFull, objectHit: DObjectHitEvents.ObjectHitInfo)
	if not objectHit.Object:isDestroyed() then return end
	objectHit.Object.object:Destroy()
end

function funcs.handleDirectHit(ray: MunitionServerFacade.RayInfo, hit: MunitionRayHitInfo.CommonFull)
	local dObject: DestructibleFacade.SelfObject? = DestructibleFacade.fromInstanceChild(hit.Hit)
	if not dObject then return end
	local damage = DamageFacade.calculateDirectDamage(ray.Body, hit, ray.MunitionConfig)
	funcs.damageObject(ray, hit, dObject, damage)
end

function funcs.handleExplosionHit(ray: MunitionServerFacade.RayInfo, hit: MunitionRayHitInfo.CommonFull, hits: MunitionHitEvents.ExplosionHits)
	local totalDamage = 0
	local foundObjects = {} :: { DestructibleFacade.SelfObject }
	for _, explosionHit: MunitionHitEvents.ExplosionHitInfo in ipairs(hits) do
		if explosionHit.ClosestBoundsDistance > ray.MunitionConfig.ExplosionConfig.Radius then continue end

		local isDescendant = false
		for _, object: DestructibleFacade.SelfObject in ipairs(foundObjects) do
			if explosionHit.Part:IsDescendantOf(object.object) then
				isDescendant = true
				break
			end
		end
		if isDescendant then continue end

		local dObject: DestructibleFacade.SelfObject? = DestructibleFacade.fromInstanceChild(explosionHit.Part)
		if not dObject then continue end
		if table.find(foundObjects, dObject) then continue end -- skip if already found
		table.insert(foundObjects, dObject)

		local damage = funcs.calculateExplosionDamage(ray, explosionHit)
		if funcs.damageObject(ray, hit, dObject, damage) then
			totalDamage += damage
		end
	end

	if ray.Player and totalDamage > 0 then
		explosionHitmark:FireClient(ray.Player, totalDamage, true)
	end
end

function funcs.damageObject(ray: MunitionServerFacade.RayInfo, hit: MunitionRayHitInfo.CommonFull, object: DestructibleFacade.SelfObject, damage: number): boolean
	if not DamageFacade.canDamageHit(ray.Player, ray.Team, hit, ray.MunitionConfig) then return false end
	object:takeDamage(damage)

	local objectHitInfo: DObjectHitEvents.ObjectHitInfo = {
		Object = object,
		Armor = DestructibleFacade.findFirstArmorInfo(hit.Hit),
		Damage = damage
	}
	DObjectHitEvents.ObjectHit:fire(ray, hit, objectHitInfo)
	return true
end

function funcs.calculateExplosionDamage(ray: MunitionServerFacade.RayInfo, hit: MunitionHitEvents.ExplosionHitInfo): number
	local config = ray.MunitionConfig
	local totalDamage: number = DestructibleFacade.getDamageForPart(config, hit.Part)
	log:debug("Calculated explosion damage for part {}, distance {}", hit.Part, hit.ClosestBoundsDistance)
	return MunitionFacade.calculateExplosionDropoff(
		totalDamage,
		hit.ClosestBoundsDistance,
		config.ExplosionConfig.DropoffStartRadius,
		config.ExplosionConfig.Radius
	)
end

return module
