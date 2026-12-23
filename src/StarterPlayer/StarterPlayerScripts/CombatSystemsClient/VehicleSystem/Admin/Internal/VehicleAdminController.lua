--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ConnectionCleaner = require(ReplicatedStorage.CombatSystemsShared.Utils.ConnectionCleaner)
local CharacterFacade = require(script.Parent.Parent.Parent.Parent.Platform.CharacterFacade)
local VehicleSystemConfig = require(ReplicatedStorage.CombatSystemsShared.VehicleSystem.VehicleSystemConfig)

-- IMPORTS INTERNAL
local VehicleDeleterToolController = require(script.Parent.ToolController.VehicleDeleterToolController)
local VehicleSpawnerToolController = require(script.Parent.ToolController.VehicleSpawnerToolController)

-- TYPES
type Cleaner = ConnectionCleaner.SelfObject

-- STATE
local current: Tool?
local currentCleaner: Cleaner?
local unequipTool: (() -> ())?
local pending: thread?

-- PUBLIC API
function module.init()
	-- SUBSCRIPTIONS
	CharacterFacade.observe(funcs.handleCharacterAdded, funcs.unequip)
end

-- INTERNAL FUNCTIONS
function funcs.handleCharacterAdded(character: Model, cleaner: Cleaner)

	local function equip(tool: Instance)
		if not tool:IsA("Tool") or tool == current then return end
		local spawner = tool:HasTag(VehicleSystemConfig.VehicleSpawnerToolTag)
		if not spawner and not tool:HasTag(VehicleSystemConfig.VehicleDeleterToolTag) then return end
		funcs.unequip()
		local toolCleaner = ConnectionCleaner.new()
		currentCleaner = toolCleaner
		toolCleaner:add(tool.Destroying:Connect(funcs.unequip))
		current = tool
		pending = task.defer(function()
			if spawner then
				VehicleSpawnerToolController.equip()
				unequipTool = VehicleSpawnerToolController.unequip
			else
				VehicleDeleterToolController.equip(tool, toolCleaner)
				unequipTool = VehicleDeleterToolController.unequip
			end
			pending = nil
		end)
	end

	-- SUBSCRIPTIONS
	cleaner:add(character.ChildAdded:Connect(equip))
	cleaner:add(character.ChildRemoved:Connect(function(child)
		if child == current then funcs.unequip() end
	end))
	for _, child in ipairs(character:GetChildren()) do equip(child) end
end

function funcs.unequip()
	if pending and coroutine.status(pending) == "suspended" then task.cancel(pending) end
	pending = nil
	if currentCleaner then currentCleaner:destroy() end
	currentCleaner = nil
	current = nil
	if unequipTool then unequipTool() end
	unequipTool = nil
end

return module
