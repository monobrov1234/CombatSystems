--!strict

local module = {}

-- IMPORTS INTERNAL
local DObjectService = require(script.Parent.Internal.DObjectService)
local DestructibleObject = require(script.Parent.Internal.DestructibleObject)

-- TYPES
export type ArmorInfo = DestructibleObject.ArmorInfo
export type SelfObject = DestructibleObject.SelfObject

-- PUBLIC API
module.getDamageForPart = DObjectService.getDamageForPart
module.findFirstArmorInfo = DObjectService.findFirstArmorInfo
module.fromInstanceChild = DestructibleObject.fromInstanceChild
module.fromInstance = DestructibleObject.fromInstance
module.parseValidateObject = DestructibleObject.parseValidateObject
module.validateObject = DestructibleObject.validateObject

return module
