--!strict

local module = {}

-- IMPORTS INTERNAL
local TurretConfigService = require(script.Parent.Internal.TurretConfigService)
local TurretUtil = require(script.Parent.Internal.TurretUtil)

-- TYPES
export type DefaultType = TurretConfigService.DefaultType
export type TurretInfo = TurretUtil.TurretInfo
export type TurretStateInfo = TurretUtil.TurretStateInfo

-- PUBLIC API
module.getConfig = TurretConfigService.getConfig
module.validateTurret = TurretUtil.validateTurret
module.findTurretSeat = TurretUtil.findTurretSeat
module.parseTurretInfo = TurretUtil.parseTurretInfo
module.findDescendantTurrets = TurretUtil.findDescendantTurrets

return module
