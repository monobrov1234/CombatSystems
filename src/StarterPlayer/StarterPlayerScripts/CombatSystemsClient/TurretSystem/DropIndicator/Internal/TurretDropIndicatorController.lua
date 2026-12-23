--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local TurretSystem = script.Parent.Parent.Parent
local MunitionFacade = require(CombatSystemsShared.MunitionSystem.MunitionFacade)
local TurretClientFacade = require(TurretSystem.Platform.TurretClientFacade)
local TurretFacade = require(CombatSystemsShared.TurretSystem.TurretFacade)
local TurretSystemConfig = require(CombatSystemsShared.TurretSystem.TurretSystemConfig)
local TurretViewEvents = require(TurretSystem.Platform.Events.TurretViewEvents)

-- IMPORTS INTERNAL
local TurretDropIndicatorEvents = require(script.Parent.Parent.Events.TurretDropIndicatorEvents)

-- STATE
local dropTask: thread?
local turretInfo: TurretFacade.TurretInfo?
local calculatingDrop = false

-- PUBLIC API
function module.init()
	-- SUBSCRIPTIONS
	UserInputService.InputBegan:Connect(funcs.handleInputBegan)
	RunService.Heartbeat:Connect(funcs.handleHeartbeat)
	TurretViewEvents.TurretViewSet:connect(funcs.handleTurretViewSet)
	TurretViewEvents.TurretViewCleared:connect(funcs.handleTurretViewCleared)
end

function module.canUseDropIndicator(): boolean
	return funcs.canUseDropIndicator()
end

-- INTERNAL FUNCTIONS
function funcs.handleTurretViewSet(newTurretInfo: TurretFacade.TurretInfo, customRayFilters: { Instance }?)
	turretInfo = newTurretInfo
end

function funcs.handleTurretViewCleared()
	if dropTask then task.cancel(dropTask) end
	dropTask = nil
	calculatingDrop = false
	turretInfo = nil
	TurretDropIndicatorEvents.DropIndicatorHideRequested:fire()
end

function funcs.handleInputBegan(input: InputObject, gameProcessed: boolean)
	if not turretInfo then return end
	if input.KeyCode == TurretSystemConfig.KeyBindings.CalculateDropKey and turretInfo.TurretConfig.DropIndicatorType == "Manual" then
		funcs.calculateDrop()
	end
end

function funcs.handleHeartbeat()
	if not turretInfo then return end
	if turretInfo.TurretConfig.DropIndicatorType ~= "Automatic" then return end

	if funcs.canUseDropIndicator() then
		TurretDropIndicatorEvents.DropIndicatorRequested:fire(TurretClientFacade.getCurrentSelectedMunition() :: string)
	else
		TurretDropIndicatorEvents.DropIndicatorHideRequested:fire()
	end
end

function funcs.calculateDrop()
	if not turretInfo then return end
	if not funcs.canUseDropIndicator() then return end
	if calculatingDrop then return end
	calculatingDrop = true

	local munitionName = TurretClientFacade.getCurrentSelectedMunition()
	TurretDropIndicatorEvents.DropCalculationRequested:fire(
		turretInfo.TurretConfig.DropManualCalcDuration,
		turretInfo.TurretConfig.DropManualStayDuration,
		munitionName :: string
	)
	dropTask = task.delay(turretInfo.TurretConfig.DropManualCalcDuration + turretInfo.TurretConfig.DropManualStayDuration, function()
		dropTask = nil
		calculatingDrop = false
	end)
end

function funcs.canUseDropIndicator(): boolean
	assert(turretInfo)
	local selectedMunition: string? = TurretClientFacade.getCurrentSelectedMunition()
	assert(selectedMunition)
	local config = MunitionFacade.getConfig(selectedMunition)
	return config and turretInfo.TurretConfig.DropIndicatorType ~= "None" and config.EnableBallistics
end

return module
