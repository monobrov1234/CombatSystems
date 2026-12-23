--!strict

local module = {}

-- IMPORTS INTERNAL
local RayTypeService = require(script.Parent.Internal.RayTypeService)
local MunitionService = require(script.Parent.Internal.MunitionService)

-- TYPES
export type RayInfoNonValid = RayTypeService.RayInfoNonValid
export type RayInfo = RayTypeService.RayInfo

-- PUBLIC API
module.convertNonValidRayInfoToServer = RayTypeService.convertNonValidRayInfoToServer
module.convertPlayerRayInfoToNonValid = RayTypeService.convertPlayerRayInfoToNonValid
module.validatePlayerRayHit = RayTypeService.validatePlayerRayHit
module.validatePlayerRayRequest = RayTypeService.validatePlayerRayRequest
module.processMunitionFire = MunitionService.processMunitionFire
module.processMunitionHit = MunitionService.processMunitionHit
module.validateRayFire = MunitionService.validateRayFire
module.validateRayHit = MunitionService.validateRayHit
module.registerFireValidator = MunitionService.registerFireValidator

return module
