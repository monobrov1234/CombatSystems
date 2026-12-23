--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Logger = require(ReplicatedStorage.CombatSystemsShared.Utils.LoggerUtil)
local MunitionRayHitInfo = require(ReplicatedStorage.CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)

-- IMPORTS INTERNAL
local MunitionEvents = require(script.Parent.Parent.Events.MunitionEvents)
local RayTypeService = require(script.Parent.RayTypeService)

-- TYPES
type ValidatorCallback = (rayInfo: RayTypeService.RayInfoNonValid) -> (RaycastParams?)

-- FINALS
local _log: Logger.SelfObject = Logger.new("MunitionService")

-- STATE
local validatorPipeline = {} :: { ValidatorCallback }

-- PUBLIC API
function module.destroy()
	table.clear(validatorPipeline)
end

function module.processMunitionFire(ray: RayTypeService.RayInfo)
	MunitionEvents.FireMunition:fire(ray)
end

function module.processMunitionHit(ray: RayTypeService.RayInfo, hit: MunitionRayHitInfo.Common)
	if not hit.Hit then return end
	MunitionEvents.PreHit:fire(ray, hit :: MunitionRayHitInfo.CommonFull)
end

function module.validateRayFire(ray: RayTypeService.RayInfoNonValid): RayTypeService.RayInfo
	assert(ray.Player, "Ambiguous validateRay call on a ray without player field")

	local raycastParams: RaycastParams?
	for _, callback: ValidatorCallback in ipairs(validatorPipeline) do
		raycastParams = callback(ray)
		if raycastParams then break end
	end

	assert(raycastParams, "Player is not using any weapon")

	return RayTypeService.convertNonValidRayInfoToServer(ray, raycastParams)
end

function module.validateRayHit(ray: RayTypeService.RayInfo, hit: MunitionRayHitInfo.Common)
end

function module.registerFireValidator(validator: ValidatorCallback)
	table.insert(validatorPipeline, validator)
	return function()
		local index = table.find(validatorPipeline, validator)
		if index then table.remove(validatorPipeline, index) end
	end
end

return module
