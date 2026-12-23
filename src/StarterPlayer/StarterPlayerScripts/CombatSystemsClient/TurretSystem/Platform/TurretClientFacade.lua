--!strict

local module = {}

-- IMPORTS INTERNAL
local TurretStateController = require(script.Parent.Internal.TurretStateController)
local TurretViewController = require(script.Parent.Internal.TurretViewController)

-- PUBLIC API
module.getCurrentRaycastParams = TurretStateController.getCurrentRaycastParams
module.getCurrentClipSize = TurretStateController.getCurrentClipSize
module.setClipSize = TurretStateController.setClipSize
module.getCurrentSelectedMunition = TurretStateController.getCurrentSelectedMunition
module.getCurrentStoredAmmo = TurretStateController.getCurrentStoredAmmo
module.getFirerateRPM = TurretStateController.getFirerateRPM
module.setTurretView = TurretViewController.setTurretView
module.invalidateTurretState = TurretViewController.invalidateTurretState
module.getCurrentTurretInfo = TurretViewController.getCurrentTurretInfo
module.getCurrentTurretState = TurretViewController.getCurrentTurretState

return module
