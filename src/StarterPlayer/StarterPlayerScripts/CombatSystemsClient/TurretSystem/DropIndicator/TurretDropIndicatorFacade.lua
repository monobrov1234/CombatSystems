--!strict

local module = {}

-- IMPORTS INTERNAL
local TurretDropIndicatorController = require(script.Parent.Internal.TurretDropIndicatorController)

-- PUBLIC API
module.canUseDropIndicator = TurretDropIndicatorController.canUseDropIndicator

return module
