--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local DestructibleFacade = require(CombatSystemsShared.MunitionSystem.Destructible.DestructibleFacade)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player
local deleteRemote = CombatSystemsShared.VehicleSystem.Events.AdminTools.ClientToServer.DeleteVehicle

-- PUBLIC API
function module.equip(tool: Tool, scope: ApplicationService.Scope)
	local mouse = player:GetMouse()
	local template = tool:WaitForChild("Highlight") :: Highlight
	local currentVehicle: Model?
	local highlight: Highlight?

	local function clearHighlight()
		if highlight then highlight:Destroy() end
		highlight = nil
	end

	-- SUBSCRIPTIONS
	scope.add(clearHighlight)
	scope.listen(tool.Activated, function()
		if currentVehicle then deleteRemote:FireServer(currentVehicle) end
	end)
	scope.listen(RunService.Heartbeat, function()
		local vehicle = funcs.findVehicle(mouse.Target)
		if vehicle == currentVehicle then return end
		currentVehicle = vehicle
		clearHighlight()
		if not vehicle or vehicle:FindFirstChildOfClass("Highlight") then return end
		local clone = template:Clone()
		clone.Enabled = true
		clone.Parent = vehicle
		highlight = clone
	end)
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
