--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsServer = ServerScriptService.CombatSystemsServer
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local GunFacade = require(CombatSystemsShared.GunSystem.GunFacade)
local GunServerFacade = require(CombatSystemsServer.GunSystem.Platform.GunServerFacade)
local MunitionEvents = require(CombatSystemsServer.MunitionSystem.Platform.Events.MunitionEvents)
local MunitionServerFacade = require(CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)

-- ROBLOX OBJECTS
local replicateFireRemote = CombatSystemsShared.GunSystem.Events.Core.ServerToClient.ReplicateFireGun

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(MunitionEvents.FireMunition, funcs.handleGunFire)
end

-- INTERNAL FUNCTIONS
function funcs.handleGunFire(rayInfo: MunitionServerFacade.RayInfo)
	local player: Player? = rayInfo.Player
	if not player then return end
	local character: Model? = player.Character
	if not character then return end

	local tool: Tool? = character:FindFirstChildOfClass("Tool")
	if not tool or not GunFacade.validateGun(tool) then return end

	local state = GunServerFacade.getGunState(tool)
	assert(state)
	local gunInfo = GunFacade.parseGunInfo(tool)

	state.SharedState.MagSize = math.max(0, state.SharedState.MagSize - 1)
	state.LastShootTime = os.clock()

	for _, pl: Player in ipairs(Players:GetPlayers()) do
		if pl == rayInfo.Player then continue end
		replicateFireRemote:FireClient(pl, gunInfo.FiringPoint)
	end
end

return module
