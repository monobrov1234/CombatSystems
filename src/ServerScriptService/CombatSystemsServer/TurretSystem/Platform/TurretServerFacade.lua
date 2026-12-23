--!strict

local module = {}

-- IMPORTS INTERNAL
local TurretStateService = require(script.Parent.Internal.TurretStateService)

-- TYPES
export type PlayerTurretInfo = TurretStateService.PlayerTurretInfo

-- PUBLIC API
module.setPlayerTurretView = TurretStateService.setPlayerTurretView
module.getPlayerCurrentTurret = TurretStateService.getPlayerCurrentTurret
module.getPlayerRaycastBlacklist = TurretStateService.getPlayerRaycastBlacklist
module.getTurretState = TurretStateService.getTurretState

return module
