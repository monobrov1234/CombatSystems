--!strict

local module = {}

-- IMPORTS INTERNAL
local GunReloadController = require(script.Parent.Internal.GunReloadController)

-- PUBLIC API
module.tryReloadGun = GunReloadController.tryReloadGun
module.isReloading = GunReloadController.isReloading

return module
