--!strict

local module = {}

-- IMPORTS INTERNAL
local TurretRotationController = require(script.Parent.Internal.TurretRotationController)

-- PUBLIC API
module.getElevation = TurretRotationController.getElevation
module.isTurretLocked = TurretRotationController.isTurretLocked

return module
