--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsClient = script.Parent.Parent.Parent.Parent
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local CursorFacade = require(CombatSystemsClient.MunitionSystem.Cursor.CursorFacade)
local GunFacade = require(CombatSystemsShared.GunSystem.GunFacade)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local MunitionSystemConfig = require(CombatSystemsShared.MunitionSystem.MunitionSystemConfig)
local Signal = require(CombatSystemsShared.Utils.Signal)

-- IMPORTS INTERNAL
local BackpackEvents = require(script.Parent.Parent.Events.BackpackEvents)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player

-- FINALS
local log: Logger.SelfObject = Logger.new("GunController")

-- STATE
local raycastParams: RaycastParams?

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(BackpackEvents.GunEquipped, funcs.handleBackpackGunEquipped, Signal.Priority.HIGH)
	scope.listen(BackpackEvents.GunUnequipped, funcs.handleBackpackGunUnequipped, Signal.Priority.HIGH)
end

function module.getRaycastParams(): RaycastParams?
	return raycastParams
end

-- INTERNAL FUNCTIONS
function funcs.handleBackpackGunEquipped(gunInfo: GunFacade.GunInfo)
	raycastParams = funcs.buildRaycastParams(gunInfo)
	CursorFacade.enableCursor()
	log:debug("Client gun equipped: {}", gunInfo.Tool.Name)
end

function funcs.handleBackpackGunUnequipped(gunInfo: GunFacade.GunInfo)
	raycastParams = nil
	CursorFacade.disableCursor()
	log:debug("Client gun unequipped: {}", gunInfo.Tool.Name)
end

function funcs.buildRaycastParams(gunInfo: GunFacade.GunInfo): RaycastParams
	local character: Model? = player.Character
	assert(character)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, gunInfo.Tool, MunitionSystemConfig.ProjectileFolder }
	return params
end

return module
