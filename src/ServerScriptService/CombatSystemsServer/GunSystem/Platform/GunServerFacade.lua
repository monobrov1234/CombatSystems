--!strict

local module = {}

-- IMPORTS INTERNAL
local GunStateService = require(script.Parent.Internal.GunStateService)

-- TYPES
export type SharedGunState = GunStateService.SharedGunState
export type GunState = GunStateService.GunState

-- PUBLIC API
module.getGunState = GunStateService.getGunState

return module
