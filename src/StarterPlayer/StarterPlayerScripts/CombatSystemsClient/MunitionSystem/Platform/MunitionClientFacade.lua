--!strict

local module = {}

-- IMPORTS INTERNAL
local MunitionController = require(script.Parent.Internal.MunitionController)

-- TYPES
export type FireMunitionInfo = MunitionController.FireMunitionInfo
export type RayInfo = MunitionController.RayInfo
export type RaySegmentInfo = MunitionController.RaySegmentInfo

-- PUBLIC API
module.fireMunition = MunitionController.fireMunition
module.processFireMunition = MunitionController.processFireMunition
module.processRaySegment = MunitionController.processRaySegment
module.processRayEnd = MunitionController.processRayEnd

return module
