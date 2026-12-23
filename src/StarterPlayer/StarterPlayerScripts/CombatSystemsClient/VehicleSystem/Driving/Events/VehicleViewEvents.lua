--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)
local VehicleFacade = require(ReplicatedStorage.CombatSystemsShared.VehicleSystem.VehicleFacade)

-- PUBLIC API
module.VehicleViewSet = Signal.new() :: Signal.Event<VehicleFacade.VehicleInfo>
module.VehicleViewCleared = Signal.new() :: Signal.Event<()>
module.DriverToolsVisibilityChanged = Signal.new() :: Signal.Event<boolean>

return module
