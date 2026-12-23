--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local MunitionSystem = script.Parent.Parent.Parent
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
function module.init()
	-- SUBSCRIPTIONS
	MunitionEvents.RayFired:connect(function(ray: MunitionClientFacade.RayInfo)
		local handler = ray.MunitionConfig.FXConfig.TrailFXHandler
		if not handler or handler.HandlerModuleName ~= script.Name then return end
		local config = handler.HandlerConfig :: Config
		assert(config.CosmeticBullet)

		local cosmeticBulletClone = config.CosmeticBullet:Clone()
		cosmeticBulletClone.Parent = MunitionSystemConfig.ProjectileFolder
		cosmeticBulletsCache[ray.RayId] = cosmeticBulletClone
	end)
	MunitionEvents.RaySegmentReached:connect(function(ray: MunitionClientFacade.RayInfo, segment: MunitionClientFacade.RaySegmentInfo)
		local handler = ray.MunitionConfig.FXConfig.TrailFXHandler
		if not handler or handler.HandlerModuleName ~= script.Name then return end

		local cosmeticBullet = cosmeticBulletsCache[ray.RayId]
		local bulletLength = cosmeticBullet.Size.Z / 2
		local baseCFrame = CFrame.new(segment.OriginPos, segment.OriginPos + segment.DirectionVec)
		cosmeticBullet.CFrame = baseCFrame * CFrame.new(0, 0, -(segment.Length - bulletLength))
	end)
	MunitionEvents.RayEnded:connect(function(ray: MunitionClientFacade.RayInfo, hit: MunitionRayHitInfo.Common)
		local handler = ray.MunitionConfig.FXConfig.TrailFXHandler
		if not handler or handler.HandlerModuleName ~= script.Name then return end

		cosmeticBulletsCache[ray.RayId]:Destroy()
		cosmeticBulletsCache[ray.RayId] = nil
	end)
end

return module
