--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)

-- PUBLIC API
module.VehicleHudEnabled = Signal.new() :: Signal.Event<()>
module.VehicleHudDisabled = Signal.new() :: Signal.Event<()>

return module
