--!strict

local module = {}

-- IMPORTS INTERNAL
local MovementController = require(script.Parent.Internal.MovementController)

-- PUBLIC API
module.setSprinting = MovementController.setSprinting
module.setCrouching = MovementController.setCrouching
module.isSprinting = MovementController.isSprinting
module.isCrouching = MovementController.isCrouching

return module
