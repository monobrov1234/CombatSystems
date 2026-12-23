--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local DamageFacade = require(CombatSystemsShared.MunitionSystem.Damage.DamageFacade)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local MunitionFacade = require(CombatSystemsShared.MunitionSystem.MunitionFacade)
local MunitionHitEvents = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Hit.Events.MunitionHitEvents)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionServerFacade = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)

-- IMPORTS INTERNAL
local HumanoidHitEvents = require(script.Parent.Parent.Events.HumanoidHitEvents)

-- ROBLOX OBJECTS
local explosionHitmark: RemoteEvent = CombatSystemsShared.MunitionSystem.Events.ClientFX.ServerToClient.ExplosionHitmark

-- FINALS
local log: Logger.SelfObject = Logger.new("HumanoidHitHandler")

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(MunitionHitEvents.DirectHit, funcs.handleDirectHit)
	scope.listen(MunitionHitEvents.ExplosionHit, funcs.handleExplosionHit)
end

-- INTERNAL FUNCTIONS
function funcs.handleDirectHit(ray: MunitionServerFacade.RayInfo, hit: MunitionRayHitInfo.CommonFull)
	local character: Model? = hit.Hit:FindFirstAncestorOfClass("Model")
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	if not DamageFacade.canDamageHit(ray.Player, ray.Team, hit, ray.MunitionConfig) then return end
	local damage: number? = DamageFacade.calculateDirectDamage(ray.Body, hit, ray.MunitionConfig)
	assert(damage)

	funcs.damageHumanoid(character, humanoid, damage)
	HumanoidHitEvents.DirectHit:fire(ray, hit, humanoid)
end

function funcs.handleExplosionHit(ray: MunitionServerFacade.RayInfo, hit: MunitionRayHitInfo.CommonFull, hitParts: MunitionHitEvents.ExplosionHits)
	local totalDamage = 0
	local foundCharacters = {} :: { Model }
	for _, explosionHit: MunitionHitEvents.ExplosionHitInfo in ipairs(hitParts) do
		local isDescendant = false
		for _, object: Model in ipairs(foundCharacters) do
			if explosionHit.Part:IsDescendantOf(object) then
				isDescendant = true
				break
			end
		end
		if isDescendant then continue end

		local character: Model? = explosionHit.Part:FindFirstAncestorOfClass("Model")
		if not character then continue end
		local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
		if not humanoid then continue end
		table.insert(foundCharacters, character)

		local damage = funcs.calculateExplosionDamage(ray, explosionHit)
		log:debug("Calculated explosion damage {} for part {}", damage, explosionHit.Part)

		local explosionHitInfo: MunitionRayHitInfo.CommonFull = {
			HitPos = explosionHit.Part.Position,
			Hit = explosionHit.Part,
		}
		if DamageFacade.canDamageHit(ray.Player, ray.Team, explosionHitInfo, ray.MunitionConfig) then
			funcs.damageHumanoid(character, humanoid, damage)
			totalDamage += damage
			HumanoidHitEvents.ExplosionHit:fire(ray, explosionHitInfo, humanoid)
		end
	end

	if ray.Player and totalDamage > 0 then
		explosionHitmark:FireClient(ray.Player, totalDamage, false)
	end
end

function funcs.damageHumanoid(character: Model, humanoid: Humanoid, damage: number)
	humanoid:TakeDamage(damage)
end

function funcs.calculateExplosionDamage(ray: MunitionServerFacade.RayInfo, hit: MunitionHitEvents.ExplosionHitInfo): number
	local config = ray.MunitionConfig
	return MunitionFacade.calculateExplosionDropoff(
		config.ExplosionConfig.HumanoidDamage,
		hit.ClosestBoundsDistance,
		config.ExplosionConfig.DropoffStartRadius,
		config.ExplosionConfig.Radius
	)
end

return module
