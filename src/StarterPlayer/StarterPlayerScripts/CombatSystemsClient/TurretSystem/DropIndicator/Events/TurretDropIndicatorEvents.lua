--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)

-- PUBLIC API
module.DropCalculationRequested = Signal.new() :: Signal.Event<number, number, string>
module.DropIndicatorRequested = Signal.new() :: Signal.Event<string>
module.DropIndicatorHideRequested = Signal.new() :: Signal.Event<()>

return module
