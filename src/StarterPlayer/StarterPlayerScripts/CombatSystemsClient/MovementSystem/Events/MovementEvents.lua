--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)

-- PUBLIC API
module.SprintStateChanged = Signal.new() :: Signal.Event<boolean, boolean>
module.CrouchingStateChanged = Signal.new() :: Signal.Event<boolean, boolean>

return module
