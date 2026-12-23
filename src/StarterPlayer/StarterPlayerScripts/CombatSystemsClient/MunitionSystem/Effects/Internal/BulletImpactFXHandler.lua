--!strict

local module = {}

-- IMPORTS
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local MunitionSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local MunitionClientFacade = require(MunitionSystem.Platform.MunitionClientFacade)
local MunitionEvents = require(MunitionSystem.Platform.Events.MunitionEvents)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionSystemConfig = require(CombatSystemsShared.MunitionSystem.MunitionSystemConfig)

-- ROBLOX OBJECTS
local assets = CombatSystemsShared.MunitionSystem.Assets.ClientFXHandler.ImpactFXHandler.BulletImpactFXHandler

-- TYPES
export type Config = {
	Color: ColorSequence,
}

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(MunitionEvents.RayEnded, function(ray: MunitionClientFacade.RayInfo, hit: MunitionRayHitInfo.Common)
		local handler = ray.MunitionConfig.FXConfig.ImpactFXHandler
		if not handler or handler.HandlerModuleName ~= script.Name then return end

		-- this is from trek
		local config = handler.HandlerConfig :: Config
		local particle = assets.Particle:Clone()
		particle.Position = hit.HitPos
		particle.Parent = MunitionSystemConfig.ProjectileFolder

		local random = math.random(1, 2)
		local sound = particle:FindFirstChild("impact" .. tostring(random))
		if sound and sound:IsA("Sound") then sound:Play() end

		for _, child in ipairs(particle:GetChildren()) do
			if not child:IsA("ParticleEmitter") then continue end
			child.Color = config.Color
			local emitSize = child:FindFirstChild("EmitSize")
			if emitSize and emitSize:IsA("IntValue") then
				child:Emit(emitSize.Value)
			end
		end

		Debris:AddItem(particle, 10)
	end)
end

return module
