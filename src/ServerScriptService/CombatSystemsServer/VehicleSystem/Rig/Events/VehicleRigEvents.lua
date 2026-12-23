--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)
local VehicleFacade = require(ReplicatedStorage.CombatSystemsShared.VehicleSystem.VehicleFacade)

-- PUBLIC API
module.DriverPromptTriggered = Signal.new() :: Signal.Event<Player, VehicleFacade.VehicleInfo, ProximityPrompt>
module.PassengerPromptTriggered = Signal.new() :: Signal.Event<Player, VehicleFacade.VehicleInfo, ProximityPrompt, Seat>
module.VehicleRigged = Signal.new() :: Signal.Event<VehicleFacade.VehicleInfo>

return module
