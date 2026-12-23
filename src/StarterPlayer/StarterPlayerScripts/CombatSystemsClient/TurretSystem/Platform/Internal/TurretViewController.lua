--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsClient = script.Parent.Parent.Parent.Parent
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local CharacterFacade = require(CombatSystemsClient.Platform.CharacterFacade)
local CursorFacade = require(CombatSystemsClient.MunitionSystem.Cursor.CursorFacade)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local TurretFacade = require(CombatSystemsShared.TurretSystem.TurretFacade)

-- IMPORTS INTERNAL
local TurretViewEvents = require(script.Parent.Parent.Events.TurretViewEvents)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player
local setTurretStateRemote = CombatSystemsShared.TurretSystem.Events.Core.ServerToClient.SetState

-- FINALS
local log: Logger.SelfObject = Logger.new("TurretViewController")

-- STATE
local turretInfo: TurretFacade.TurretInfo?
local turretState: TurretFacade.TurretStateInfo?

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	CharacterFacade.observe(scope, funcs.handleCharacterAdded)
	scope.listen(setTurretStateRemote.OnClientEvent, funcs.handleSetTurretState)
end

function module.setTurretView(turretModel: Model?, customRayFilters: { Instance }?)
	log:debug("Set turret view called for turret {}", turretModel and turretModel.Name or nil)

	if not turretModel then
		funcs.clearTurretView()
		return
	end

	local character: Model? = player.Character
	assert(character)
	turretInfo = TurretFacade.parseTurretInfo(turretModel)
	assert(turretInfo)

	TurretViewEvents.TurretViewSet:fire(turretInfo, customRayFilters)
	log:debug("Local turret view set")
end

function module.invalidateTurretState()
	turretState = nil
	TurretViewEvents.TurretStateChanged:fire(turretState)
end

function module.getCurrentTurretInfo(): TurretFacade.TurretInfo?
	return turretInfo
end

function module.getCurrentTurretState(): TurretFacade.TurretStateInfo?
	return turretState
end

-- INTERNAL FUNCTIONS
function funcs.handleCharacterAdded(_character: Model, scope: ApplicationService.Scope)
	scope.add(function()
		if turretInfo then funcs.clearTurretView() end
		turretState = nil
	end)
end

function funcs.clearTurretView()
	if not turretInfo then return end
	TurretViewEvents.TurretViewCleared:fire()
	turretInfo = nil
	turretState = nil
	CursorFacade.disableCursor()
end

function funcs.handleSetTurretState(newTurretState: TurretFacade.TurretStateInfo)
	turretState = newTurretState
	TurretViewEvents.TurretStateChanged:fire(newTurretState)
	log:debug("Local turret state set")
end

return module
