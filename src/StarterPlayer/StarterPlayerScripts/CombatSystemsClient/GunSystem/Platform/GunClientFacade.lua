--!strict

local module = {}

-- IMPORTS INTERNAL
local BackpackController = require(script.Parent.Internal.BackpackController)
local GunController = require(script.Parent.Internal.GunController)

-- TYPES
export type SharedGunState = BackpackController.SharedGunState
export type GunState = BackpackController.GunState

-- PUBLIC API
module.getStateFor = BackpackController.getStateFor
module.resolveAnim = BackpackController.resolveAnim
module.getLoadedAnimsFor = BackpackController.getLoadedAnimsFor
module.getEquippedGun = BackpackController.getEquippedGun
module.getRaycastParams = GunController.getRaycastParams

return module
