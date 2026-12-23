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
local MunitionEvents = require(CombatSystemsServer.MunitionSystem.Platform.Events.MunitionEvents)
local MunitionServerFacade = require(CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)
local TurretFacade = require(CombatSystemsShared.TurretSystem.TurretFacade)
local TurretServerFacade = require(CombatSystemsServer.TurretSystem.Platform.TurretServerFacade)

-- ROBLOX OBJECTS
local replicateFireSoundRemote = CombatSystemsShared.TurretSystem.Events.Core.ServerToClient.ReplicateFireSound

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(MunitionEvents.FireMunition, funcs.handleTurretFire)
end

-- INTERNAL FUNCTIONS
function funcs.handleTurretFire(rayInfo: MunitionServerFacade.RayInfo)
	local player: Player? = rayInfo.Player
	if not player then return end
	local character: Model? = player.Character
	if not character then return end

	local turretInfo: TurretFacade.TurretInfo? = TurretServerFacade.getPlayerCurrentTurret(player)
	if not turretInfo then return end
	local stateInfo = TurretServerFacade.getTurretState(turretInfo)
	assert(stateInfo)

	local munitionName = rayInfo.MunitionConfig.MunitionName
	if stateInfo.UsingMainGun then
		assert(stateInfo.ClipSizeStorage[munitionName] > 0)
		stateInfo.ClipSizeStorage[munitionName] -= 1
	else
		assert(stateInfo.CoaxClipSize > 0)
		stateInfo.CoaxClipSize -= 1
	end

	for _, pl: Player in ipairs(Players:GetPlayers()) do
		if pl == player then continue end
		replicateFireSoundRemote:FireClient(pl, stateInfo.UsingMainGun and turretInfo.FiringPoint or turretInfo.FiringPointCoax, stateInfo.UsingMainGun)
	end
end

return module
