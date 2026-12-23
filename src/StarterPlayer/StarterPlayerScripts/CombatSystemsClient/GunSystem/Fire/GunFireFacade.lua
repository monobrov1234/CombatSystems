--!strict

local module = {}

-- IMPORTS INTERNAL
local GunFireController = require(script.Parent.Internal.GunFireController)

-- PUBLIC API
module.isFiring = GunFireController.isFiring

return module
