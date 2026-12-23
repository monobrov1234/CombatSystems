--!strict

local module = {}

-- IMPORTS INTERNAL
local BoundsUtil = require(script.Parent.Internal.BoundsUtil)
local DropoffUtil = require(script.Parent.Internal.DropoffUtil)
local MunitionConfigService = require(script.Parent.Internal.MunitionConfigService)

-- TYPES
export type DefaultType = MunitionConfigService.DefaultType

-- PUBLIC API
module.distanceToPartBounds = BoundsUtil.distanceToPartBounds
module.calculateExplosionDropoff = DropoffUtil.calculateExplosionDropoff
module.calculateDropoff = DropoffUtil.calculateDropoff
module.getConfig = MunitionConfigService.getConfig
module.getDefaultConfig = MunitionConfigService.getDefaultConfig

return module
