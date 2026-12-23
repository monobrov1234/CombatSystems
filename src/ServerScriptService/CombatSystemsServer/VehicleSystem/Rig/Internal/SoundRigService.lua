--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local RigUtil = require(ServerScriptService.CombatSystemsServer.Platform.RigUtil)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)

-- PUBLIC API
function module.rig(info: VehicleFacade.VehicleInfo)
	local soundConfig = info.VehicleConfig.DecorConfig.SoundsConfig
	RigUtil.attachSound("Enter", soundConfig.Enter, info.DriverSeat)
	RigUtil.attachSound("Dismount", soundConfig.Dismount, info.DriverSeat)
	RigUtil.attachSound("EngineIdle", soundConfig.EngineIdle, info.EnginePart)
	RigUtil.attachSound("EngineMove", soundConfig.EngineMove, info.EnginePart)
end

return module
