--!strict

local module = {}

-- IMPORTS INTERNAL
local SharedDamageService = require(script.Parent.Internal.SharedDamageService)

-- TYPES
export type DamageHandler = SharedDamageService.DamageHandler

-- PUBLIC API
module.canDamageHit = SharedDamageService.canDamageHit
module.calculateDirectDamage = SharedDamageService.calculateDirectDamage
module.registerDamageHandler = SharedDamageService.registerDamageHandler

return module
