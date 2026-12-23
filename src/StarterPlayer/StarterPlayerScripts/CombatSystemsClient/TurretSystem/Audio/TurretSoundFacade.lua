--!strict

local module = {}

-- IMPORTS INTERNAL
local TurretSoundController = require(script.Parent.Internal.TurretSoundController)

-- PUBLIC API
module.play = TurretSoundController.play

return module
