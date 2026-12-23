--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)
local TurretFacade = require(ReplicatedStorage.CombatSystemsShared.TurretSystem.TurretFacade)

-- PUBLIC API
module.SeatPromptTriggered = Signal.new() :: Signal.Event<Player, TurretFacade.TurretInfo, ProximityPrompt>

return module
