--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)

-- PUBLIC API
module.ReloadStarted = Signal.new() :: Signal.Event<number>
module.GunSwitched = Signal.new() :: Signal.Event<boolean>

return module
