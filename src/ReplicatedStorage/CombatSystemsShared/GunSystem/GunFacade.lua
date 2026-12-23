--!strict

local module = {}

-- IMPORTS INTERNAL
local GunConfigService = require(script.Parent.Internal.GunConfigService)
local GunUtil = require(script.Parent.Internal.GunUtil)

-- TYPES
export type SharedGunState = {
	MagSize: number,
	AmmoSize: number,
}
export type DefaultType = GunConfigService.DefaultType
export type GunInfo = GunUtil.GunInfo

-- PUBLIC API
module.getConfig = GunConfigService.getConfig
module.validateGun = GunUtil.validateGun
module.parseGunInfo = GunUtil.parseGunInfo

return module
