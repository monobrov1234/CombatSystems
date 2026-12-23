--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local MunitionFacade = require(CombatSystemsShared.MunitionSystem.MunitionFacade)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionRayInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayInfo)

-- TYPES
export type DamageHandler = {
	canDamageHit: (shooter: Player?, shooterTeam: Team?, hit: MunitionRayHitInfo.CommonFull, config: MunitionFacade.DefaultType) -> boolean,
	calculateDirectDamage: (ray: MunitionRayInfo.Common, hit: MunitionRayHitInfo.CommonFull, config: MunitionFacade.DefaultType) -> number?
}

-- STATE
local damageHandlerPipeline = {} :: { DamageHandler }

-- PUBLIC API
function module.destroy()
	table.clear(damageHandlerPipeline)
end

function module.canDamageHit(shooter: Player?, shooterTeam: Team?, hit: MunitionRayHitInfo.CommonFull, config: MunitionFacade.DefaultType): boolean
	for _, handler: DamageHandler in ipairs(damageHandlerPipeline) do
		if not handler.canDamageHit(shooter, shooterTeam, hit, config) then
			return false
		end
	end

	return true
end

function module.calculateDirectDamage(ray: MunitionRayInfo.Common, hit: MunitionRayHitInfo.CommonFull, config: MunitionFacade.DefaultType): number
	for _, handler: DamageHandler in ipairs(damageHandlerPipeline) do
		local resolvedDamage: number? = handler.calculateDirectDamage(ray, hit, config)
		if resolvedDamage ~= nil then
			return resolvedDamage
		end
	end

	return 0
end

function module.registerDamageHandler(handler: DamageHandler)
	table.insert(damageHandlerPipeline, handler)
	return function()
		local index = table.find(damageHandlerPipeline, handler)
		if index then table.remove(damageHandlerPipeline, index) end
	end
end

return module
