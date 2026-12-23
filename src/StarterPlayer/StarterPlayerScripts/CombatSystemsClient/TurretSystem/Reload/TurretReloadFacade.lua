--!strict

local module = {}

-- IMPORTS INTERNAL
local TurretReloadController = require(script.Parent.Internal.TurretReloadController)

-- PUBLIC API
module.isReloading = TurretReloadController.isReloading
module.isReloadingCoax = TurretReloadController.isReloadingCoax
module.getReloadEndTime = TurretReloadController.getReloadEndTime

return module
