--!strict

local module = {}

-- IMPORTS
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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
local lifetime: ApplicationService.Scope
local speed = 3500

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	lifetime = scope

	-- SUBSCRIPTIONS
	scope.listen(MunitionEvents.RayEnded, function(ray: MunitionClientFacade.RayInfo, hit: MunitionRayHitInfo.Common)
		local handler = ray.MunitionConfig.FXConfig.TrailFXHandler
		if not handler or handler.HandlerModuleName ~= script.Name then return end

		local config = handler.HandlerConfig :: Config
		local cosmeticBullet = config.CosmeticBullet
		local bullet = cosmeticBullet:Clone()
		bullet.Anchored = true
		bullet.CanCollide = false
		bullet.CanQuery = false
		bullet.CanTouch = false
		bullet.Parent = MunitionSystemConfig.ProjectileFolder

		local originPos = (ray.Origin and ray.Origin.Position) or ray.Body.InitOriginPos
		local direction = hit.HitPos - originPos
		local distance = direction.Magnitude

		if distance <= 0.001 then
			bullet.CFrame = CFrame.new(hit.HitPos)
			Debris:AddItem(bullet, 0.05)
			return
		end

		local dirUnit = direction / distance
		bullet.CFrame = CFrame.new(originPos, originPos + dirUnit)

		local traveled = 0
		local trail = lifetime.child(bullet)
		trail.listen(RunService.RenderStepped, function(dt: number)
			if traveled == 0 then
				originPos = (ray.Origin and ray.Origin.Position) or ray.Body.InitOriginPos
			end

			if bullet.Parent and traveled < distance then
				local pos = originPos + dirUnit * traveled
				bullet.CFrame = CFrame.new(pos, pos + dirUnit)
				traveled += speed * dt
			else
				bullet.CFrame = CFrame.new(hit.HitPos, hit.HitPos + dirUnit)
				trail.destroy()
				Debris:AddItem(bullet, 0.05)
			end
		end)
	end)
end

return module
