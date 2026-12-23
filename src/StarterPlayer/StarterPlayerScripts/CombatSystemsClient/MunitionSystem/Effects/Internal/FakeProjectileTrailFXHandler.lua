--!strict

local module = {}

-- IMPORTS
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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

-- FINALS
local SPEED = 3500

-- PUBLIC API
function module.init()
	-- SUBSCRIPTIONS
	MunitionEvents.RayEnded:connect(function(ray: MunitionClientFacade.RayInfo, hit: MunitionRayHitInfo.Common)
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
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function(dt: number)
			if traveled == 0 then
				originPos = (ray.Origin and ray.Origin.Position) or ray.Body.InitOriginPos
			end

			if bullet.Parent and traveled < distance then
				local pos = originPos + dirUnit * traveled
				bullet.CFrame = CFrame.new(pos, pos + dirUnit)
				traveled += SPEED * dt
			else
				bullet.CFrame = CFrame.new(hit.HitPos, hit.HitPos + dirUnit)
				Debris:AddItem(bullet, 0.05)
				connection:Disconnect()
			end
		end)
	end)
end

return module
