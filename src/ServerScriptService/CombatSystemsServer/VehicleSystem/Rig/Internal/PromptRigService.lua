--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local RigUtil = require(ServerScriptService.CombatSystemsServer.Platform.RigUtil)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)
local VehicleSystemConfig = require(CombatSystemsShared.VehicleSystem.VehicleSystemConfig)

-- IMPORTS INTERNAL
local VehicleRigEvents = require(script.Parent.Parent.Events.VehicleRigEvents)

-- PUBLIC API
function module.rig(info: VehicleFacade.VehicleInfo)
	funcs.rigDriverPrompt(info)
	for _, seat in ipairs(VehicleFacade.findVehiclePassengerSeats(info.VehicleModel)) do
		funcs.rigPassengerPrompt(info, seat)
	end
end

-- INTERNAL FUNCTIONS
function funcs.rigDriverPrompt(info: VehicleFacade.VehicleInfo)
	local config = info.VehicleConfig.SeatConfig
	local prompt = RigUtil.createPrompt(info.DriverSeat, VehicleSystemConfig.BasePrompt, "Drive")
	prompt.ObjectText = info.VehicleModel.Name
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = config.DriverPromptHoldDuration
	prompt.MaxActivationDistance = config.DriverPromptDistance

	-- SUBSCRIPTIONS
	prompt.Triggered:Connect(function(player: Player)
		VehicleRigEvents.DriverPromptTriggered:fire(player, info, prompt)
	end)
	prompt.Parent = info.DriverSeat
end

function funcs.rigPassengerPrompt(info: VehicleFacade.VehicleInfo, seat: Seat)
	local config = info.VehicleConfig.SeatConfig
	local prompt = RigUtil.createPrompt(seat, VehicleSystemConfig.BasePrompt, "Sit")
	prompt.ObjectText = (seat:GetAttribute("SeatName") :: string?) or info.VehicleModel.Name
	prompt.KeyboardKeyCode = Enum.KeyCode.Q
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = config.PassengerPromptHoldDuration
	prompt.MaxActivationDistance = config.PassengerPromptDistance

	-- SUBSCRIPTIONS
	prompt.Triggered:Connect(function(player: Player)
		VehicleRigEvents.PassengerPromptTriggered:fire(player, info, prompt, seat)
	end)
	prompt.Parent = seat
end

return module
