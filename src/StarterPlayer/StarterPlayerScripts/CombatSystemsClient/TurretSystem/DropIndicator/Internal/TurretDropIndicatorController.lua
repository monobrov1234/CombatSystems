--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local TurretSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local ConnectionCleaner = require(CombatSystemsShared.Utils.ConnectionCleaner)
local MunitionFacade = require(CombatSystemsShared.MunitionSystem.MunitionFacade)
local TurretClientFacade = require(TurretSystem.Platform.TurretClientFacade)
local TurretFacade = require(CombatSystemsShared.TurretSystem.TurretFacade)
local TurretSystemConfig = require(CombatSystemsShared.TurretSystem.TurretSystemConfig)
local TurretViewEvents = require(TurretSystem.Platform.Events.TurretViewEvents)

-- IMPORTS INTERNAL
local TurretDropIndicatorEvents = require(script.Parent.Parent.Events.TurretDropIndicatorEvents)

-- FINALS
local cleaner = ConnectionCleaner.new()

-- STATE
local turretInfo: TurretFacade.TurretInfo?
local calculatingDrop = false

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(UserInputService.InputBegan, funcs.handleInputBegan)
	scope.listen(RunService.Heartbeat, funcs.handleHeartbeat)
	scope.listen(TurretViewEvents.TurretViewSet, funcs.handleTurretViewSet)
	scope.listen(TurretViewEvents.TurretViewCleared, funcs.handleTurretViewCleared)
end

function module.destroy()
	cleaner:disconnectAll()
end

function module.canUseDropIndicator(): boolean
	return funcs.getDropMunition() ~= nil
end

-- INTERNAL FUNCTIONS
function funcs.handleTurretViewSet(newTurretInfo: TurretFacade.TurretInfo, customRayFilters: { Instance }?)
	turretInfo = newTurretInfo
end

function funcs.handleTurretViewCleared()
	cleaner:disconnectAll()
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

	local munitionName = funcs.getDropMunition()
	if munitionName then
		TurretDropIndicatorEvents.DropIndicatorRequested:fire(munitionName)
	else
		TurretDropIndicatorEvents.DropIndicatorHideRequested:fire()
	end
end

function funcs.calculateDrop()
	if not turretInfo then return end
	local munitionName = funcs.getDropMunition()
	if not munitionName then return end
	if calculatingDrop then return end
	calculatingDrop = true

	TurretDropIndicatorEvents.DropCalculationRequested:fire(
		turretInfo.TurretConfig.DropManualCalcDuration,
		turretInfo.TurretConfig.DropManualStayDuration,
		munitionName
	)
	cleaner:add(task.delay(turretInfo.TurretConfig.DropManualCalcDuration + turretInfo.TurretConfig.DropManualStayDuration, function()
		calculatingDrop = false
	end))
end

function funcs.getDropMunition(): string?
	if not turretInfo or turretInfo.TurretConfig.DropIndicatorType == "None" then return nil end
	local selectedMunition = TurretClientFacade.getCurrentSelectedMunition()
	if not selectedMunition then return nil end
	local config = MunitionFacade.getConfig(selectedMunition)
	return if config and config.EnableBallistics then selectedMunition else nil
end

return module
