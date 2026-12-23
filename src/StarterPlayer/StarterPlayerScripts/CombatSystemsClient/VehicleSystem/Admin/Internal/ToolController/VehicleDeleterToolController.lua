--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ConnectionCleaner = require(CombatSystemsShared.Utils.ConnectionCleaner)
local DestructibleFacade = require(CombatSystemsShared.MunitionSystem.Destructible.DestructibleFacade)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player
local deleteRemote = CombatSystemsShared.VehicleSystem.Events.AdminTools.ClientToServer.DeleteVehicle

-- STATE
local highlight: Highlight?

-- PUBLIC API
function module.equip(tool: Tool, cleaner: ConnectionCleaner.SelfObject)
	local mouse = player:GetMouse()
	local template = tool:WaitForChild("Highlight") :: Highlight
	local currentVehicle: Model?

	-- SUBSCRIPTIONS
	cleaner:add(tool.Activated:Connect(function()
		if currentVehicle then deleteRemote:FireServer(currentVehicle) end
	end))
	cleaner:add(RunService.Heartbeat:Connect(function()
		local vehicle = funcs.findVehicle(mouse.Target)
		if vehicle == currentVehicle then return end
		currentVehicle = vehicle
		module.unequip()
		if not vehicle or vehicle:FindFirstChildOfClass("Highlight") then return end
		local clone = template:Clone()
		clone.Enabled = true
		clone.Parent = vehicle
		highlight = clone
	end))
end

function module.unequip()
	if highlight then highlight:Destroy() end
	highlight = nil
end

-- INTERNAL FUNCTIONS
function funcs.findVehicle(target: Instance?): Model?
	if not target then return nil end
	local object = DestructibleFacade.fromInstanceChild(target)
	if not object or not object.object:IsA("Model") then return nil end
	if not VehicleFacade.validateVehicle(object.object) then return nil end
	return object.object
end

return module
