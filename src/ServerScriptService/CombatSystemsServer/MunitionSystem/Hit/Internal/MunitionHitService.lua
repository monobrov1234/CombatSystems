--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local MunitionEvents = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.Events.MunitionEvents)
local MunitionFacade = require(CombatSystemsShared.MunitionSystem.MunitionFacade)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionServerFacade = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)

-- IMPORTS INTERNAL
local MunitionHitEvents = require(script.Parent.Parent.Events.MunitionHitEvents)

-- FINALS
local _log: Logger.SelfObject = Logger.new("MunitionHitService")

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(MunitionEvents.PreHit, funcs.handleHit)
end

-- INTERNAL FUNCTIONS
function funcs.handleHit(ray: MunitionServerFacade.RayInfo, hit: MunitionRayHitInfo.CommonFull)
	if not hit.Hit then return end
	if ray.MunitionConfig.CanExplode then
		MunitionHitEvents.ExplosionHit:fire(ray, hit, funcs.calculateExplosionHits(ray, hit))
	end

	MunitionHitEvents.DirectHit:fire(ray, hit)
end

function funcs.calculateExplosionHits(ray: MunitionServerFacade.RayInfo, hit: MunitionRayHitInfo.CommonFull): MunitionHitEvents.ExplosionHits
	local config = ray.MunitionConfig
	local explosionConfig = config.ExplosionConfig

	local totalRadius = explosionConfig.Radius * 2
	local size = Vector3.new(totalRadius, totalRadius, totalRadius)

	local overlapParams = OverlapParams.new()
	overlapParams.FilterDescendantsInstances = ray.RaycastParams.FilterDescendantsInstances

	local hits: MunitionHitEvents.ExplosionHits = {}
	local boxParts: { BasePart } = workspace:GetPartBoundsInBox(CFrame.new(hit.HitPos), size, overlapParams)
	for _, part: BasePart in ipairs(boxParts) do
		table.insert(
			hits,
			{
				Part = part,
				ClosestBoundsDistance = MunitionFacade.distanceToPartBounds(hit.HitPos, part),
			} :: MunitionHitEvents.ExplosionHitInfo
		)
	end

	table.sort(hits, function(a: MunitionHitEvents.ExplosionHitInfo, b: MunitionHitEvents.ExplosionHitInfo)
		return a.ClosestBoundsDistance < b.ClosestBoundsDistance
	end)

	return hits
end

return module
