--!strict

local module = {}

-- IMPORTS INTERNAL
local TurretRigService = require(script.Parent.Internal.TurretRigService)

-- PUBLIC API
module.promptTurrets = TurretRigService.promptTurrets
module.promptTurret = TurretRigService.promptTurret
module.rigTurrets = TurretRigService.rigTurrets
module.rigTurret = TurretRigService.rigTurret

return module
