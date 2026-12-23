--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local MunitionSystemConfig = require(CombatSystemsShared.MunitionSystem.MunitionSystemConfig)
local Signal = require(CombatSystemsShared.Utils.Signal)
local TurretFacade = require(CombatSystemsShared.TurretSystem.TurretFacade)

-- IMPORTS INTERNAL
local TurretViewEvents = require(script.Parent.Parent.Events.TurretViewEvents)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player

-- STATE
local turretInfo: TurretFacade.TurretInfo?
local turretState: TurretFacade.TurretStateInfo?
local fireRaycastParams: RaycastParams?

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(TurretViewEvents.TurretViewSet, funcs.handleTurretViewSet, Signal.Priority.HIGH)
	scope.listen(TurretViewEvents.TurretStateChanged, funcs.handleTurretStateChanged, Signal.Priority.HIGH)
	scope.listen(TurretViewEvents.TurretViewCleared, funcs.handleTurretViewCleared, Signal.Priority.HIGH)
end

function module.getCurrentRaycastParams(): RaycastParams?
	return fireRaycastParams
end

function module.getCurrentClipSize(): number?
	if not turretState or not turretInfo then
		return nil
	end
	if turretState.UsingMainGun then
		return turretState.ClipSizeStorage[turretState.SelectedMunition] or nil
	else
		return turretState.CoaxClipSize
	end
end

function module.setClipSize(clipSize: number)
	assert(turretState)
	if turretState.UsingMainGun then
		turretState.ClipSizeStorage[turretState.SelectedMunition] = clipSize
	else
		turretState.CoaxClipSize = clipSize
	end
end

function module.getCurrentSelectedMunition(): string?
	local info = turretInfo
	local state = turretState
	if not state or not info then return nil end
	return state.UsingMainGun and state.SelectedMunition or info.TurretConfig.GunConfig.CoaxConfig.AmmoType
end

function module.getCurrentStoredAmmo(): number?
	if not turretState or not turretInfo then return nil end
	if turretState.UsingMainGun then
		return turretState.MunitionStorage[turretState.SelectedMunition] or 0
	else return turretState.CoaxAmmoSize end
end

function module.getFirerateRPM(): number?
	local info = turretInfo
	local state = turretState
	if not info or not state then return nil end
	return state.UsingMainGun and info.TurretConfig.GunConfig.FirerateRPM or info.TurretConfig.GunConfig.CoaxConfig.FirerateRPM
end

-- INTERNAL FUNCTIONS
function funcs.handleTurretViewSet(newTurretInfo: TurretFacade.TurretInfo, customRayFilters: { Instance }?)
	turretInfo = newTurretInfo
	fireRaycastParams = funcs.buildRaycastParams(customRayFilters)
end

function funcs.handleTurretViewCleared()
	turretInfo = nil
	turretState = nil
	fireRaycastParams = nil
end

function funcs.handleTurretStateChanged(newTurretState: TurretFacade.TurretStateInfo?)
	turretState = newTurretState
end

function funcs.buildRaycastParams(customRayFilters: { Instance }?): RaycastParams
	assert(turretInfo)
	assert(player.Character)

	local filterDescendantsInstances: { Instance } = { turretInfo.TurretModel, player.Character, MunitionSystemConfig.ProjectileFolder }
	if customRayFilters then
		for _, instance: Instance in ipairs(customRayFilters) do
			table.insert(filterDescendantsInstances, instance)
		end
	end

	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = filterDescendantsInstances
	return raycastParams
end

return module
