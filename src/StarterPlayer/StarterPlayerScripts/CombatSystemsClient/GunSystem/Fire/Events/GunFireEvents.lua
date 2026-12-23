--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)

-- PUBLIC API
module.FireGun = Signal.new() :: Signal.Event<()>

return module
