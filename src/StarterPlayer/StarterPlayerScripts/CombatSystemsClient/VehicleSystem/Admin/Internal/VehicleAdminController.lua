--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ApplicationService = require(ReplicatedStorage.CombatSystemsShared.ApplicationService)
local CharacterFacade = require(script.Parent.Parent.Parent.Parent.Platform.CharacterFacade)
local VehicleSystemConfig = require(ReplicatedStorage.CombatSystemsShared.VehicleSystem.VehicleSystemConfig)

-- IMPORTS INTERNAL
local VehicleDeleterToolController = require(script.Parent.ToolController.VehicleDeleterToolController)
local VehicleSpawnerToolController = require(script.Parent.ToolController.VehicleSpawnerToolController)

-- TYPES
type Scope = ApplicationService.Scope

-- PUBLIC API
function module.init(scope: Scope)
	-- SUBSCRIPTIONS
	CharacterFacade.observe(scope, funcs.handleCharacterAdded)
end

-- INTERNAL FUNCTIONS
function funcs.handleCharacterAdded(character: Model, scope: Scope)
	local current: Tool?
	local toolScope: Scope?

	local function equip(tool: Instance)
		if not tool:IsA("Tool") or tool == current then return end
		local spawner = tool:HasTag(VehicleSystemConfig.VehicleSpawnerToolTag)
		if not spawner and not tool:HasTag(VehicleSystemConfig.VehicleDeleterToolTag) then return end
		if toolScope then toolScope.destroy() end
		local lifetime = scope.child(tool)
		toolScope = lifetime
		current = tool
		lifetime.add(function()
			toolScope = nil
			current = nil
		end)
		lifetime.spawn(function()
			if spawner then
				VehicleSpawnerToolController.equip(lifetime)
			else
				VehicleDeleterToolController.equip(tool, lifetime)
			end
		end)
	end

	-- SUBSCRIPTIONS
	scope.listen(character.ChildAdded, equip)
	scope.listen(character.ChildRemoved, function(child)
		if child == current and toolScope then toolScope.destroy() end
	end)
	for _, child in ipairs(character:GetChildren()) do equip(child) end
end

return module
