--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local MunitionSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local MunitionClientFacade = require(MunitionSystem.Platform.MunitionClientFacade)
local MunitionEvents = require(MunitionSystem.Platform.Events.MunitionEvents)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionSystemConfig = require(CombatSystemsShared.MunitionSystem.MunitionSystemConfig)

-- TYPES
export type Config = {
	CosmeticBullet: BasePart,
}

-- STATE
local cosmeticBulletsCache = {} :: { [string]: BasePart }

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(MunitionEvents.RayFired, function(ray: MunitionClientFacade.RayInfo)
		local handler = ray.MunitionConfig.FXConfig.TrailFXHandler
		if not handler or handler.HandlerModuleName ~= script.Name then return end
		local config = handler.HandlerConfig :: Config
		assert(config.CosmeticBullet)

		local cosmeticBulletClone = config.CosmeticBullet:Clone()
		cosmeticBulletClone.Parent = MunitionSystemConfig.ProjectileFolder
		cosmeticBulletsCache[ray.RayId] = cosmeticBulletClone
	end)
	scope.listen(MunitionEvents.RaySegmentReached, function(ray: MunitionClientFacade.RayInfo, segment: MunitionClientFacade.RaySegmentInfo)
		local handler = ray.MunitionConfig.FXConfig.TrailFXHandler
		if not handler or handler.HandlerModuleName ~= script.Name then return end

		local cosmeticBullet = cosmeticBulletsCache[ray.RayId]
		if not cosmeticBullet then return end
		local bulletLength = cosmeticBullet.Size.Z / 2
		local baseCFrame = CFrame.new(segment.OriginPos, segment.OriginPos + segment.DirectionVec)
		cosmeticBullet.CFrame = baseCFrame * CFrame.new(0, 0, -(segment.Length - bulletLength))
	end)
	scope.listen(MunitionEvents.RayEnded, function(ray: MunitionClientFacade.RayInfo, hit: MunitionRayHitInfo.Common)
		local handler = ray.MunitionConfig.FXConfig.TrailFXHandler
		if not handler or handler.HandlerModuleName ~= script.Name then return end

		local bullet = cosmeticBulletsCache[ray.RayId]
		if bullet then bullet:Destroy() end
		cosmeticBulletsCache[ray.RayId] = nil
	end)
end

function module.destroy()
	for _, bullet in pairs(cosmeticBulletsCache) do bullet:Destroy() end
	table.clear(cosmeticBulletsCache)
end

return module
