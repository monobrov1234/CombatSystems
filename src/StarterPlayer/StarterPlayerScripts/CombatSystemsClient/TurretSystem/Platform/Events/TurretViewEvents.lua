--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)
local TurretFacade = require(ReplicatedStorage.CombatSystemsShared.TurretSystem.TurretFacade)

-- PUBLIC API
module.TurretViewSet = Signal.new() :: Signal.Event<TurretFacade.TurretInfo, { Instance }?>
module.TurretViewCleared = Signal.new() :: Signal.Event<()>
module.TurretStateChanged = Signal.new() :: Signal.Event<TurretFacade.TurretStateInfo?>

return module
