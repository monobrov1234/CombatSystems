--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GunFacade = require(ReplicatedStorage.CombatSystemsShared.GunSystem.GunFacade)
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)

-- PUBLIC API
module.GunEquipped = Signal.new() :: Signal.Event<Player, GunFacade.GunInfo>
module.GunUnequipped = Signal.new() :: Signal.Event<Player, GunFacade.GunInfo>

return module
