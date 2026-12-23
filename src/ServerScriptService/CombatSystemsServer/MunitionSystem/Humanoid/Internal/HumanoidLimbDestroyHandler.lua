--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local MunitionRayHitInfo = require(ReplicatedStorage.CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionServerFacade = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)

-- IMPORTS INTERNAL
local HumanoidHitEvents = require(script.Parent.Parent.Events.HumanoidHitEvents)

-- STATE
local limbs: {string} = {"Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg"}

-- PUBLIC API
function module.init()
	-- SUBSCRIPTIONS
	HumanoidHitEvents.DirectHit:connect(funcs.handleHit)
	HumanoidHitEvents.ExplosionHit:connect(funcs.handleHit)
end

-- INTERNAL FUNCTIONS
function funcs.handleHit(ray: MunitionServerFacade.RayInfo, hit: MunitionRayHitInfo.CommonFull, humanoid: Humanoid)
	if ray.MunitionConfig.LimbDestroyChance <= 0 then return end
	if not table.find(limbs, hit.Hit.Name) then return end
	if math.random(1, 100) > ray.MunitionConfig.LimbDestroyChance then return end

	for _, joint in hit.Hit:GetJoints() do
		joint:Destroy()
	end

end

return module
