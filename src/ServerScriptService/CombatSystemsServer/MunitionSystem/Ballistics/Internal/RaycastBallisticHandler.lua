--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionRayInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayInfo)
local MunitionServerFacade = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)

-- ROBLOX OBJECTS
local fireMunitionRemote = CombatSystemsShared.MunitionSystem.Events.Core.ClientToServer.FireMunition
local replicationRemote = CombatSystemsShared.MunitionSystem.Events.Core.ServerToClient.ReplicateFireMunition

-- FINALS
local _log: Logger.SelfObject = Logger.new("RaycastBallisticHandlerServer")

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(fireMunitionRemote.OnServerEvent, funcs.handleFireMunitionRaycast)
end

-- INTERNAL FUNCTIONS
function funcs.handleFireMunitionRaycast(player: Player, rayRequest: MunitionRayInfo.ClientRequest, hit: MunitionRayHitInfo.Common)
	MunitionServerFacade.validatePlayerRayRequest(player, rayRequest)
	MunitionServerFacade.validatePlayerRayHit(player, hit)

	local rayNonValid: MunitionServerFacade.RayInfoNonValid = MunitionServerFacade.convertPlayerRayInfoToNonValid(player, rayRequest)
	assert(not rayNonValid.MunitionConfig.EnableBallistics) -- smoke check: raycast munitions must have ballistics disabled

	local serverRay: MunitionServerFacade.RayInfo = MunitionServerFacade.validateRayFire(rayNonValid)
	MunitionServerFacade.processMunitionFire(serverRay)

	if hit.Hit then
		MunitionServerFacade.validateRayHit(serverRay, hit)
		MunitionServerFacade.processMunitionHit(serverRay, hit)
	end

	local serverReplication: MunitionRayInfo.ServerReplication = {
		Player = player,
		Team = player.Team,
		RayId = rayRequest.RayId,
		MunitionName = rayRequest.MunitionName,
		Origin = rayRequest.Origin,
		Body = rayRequest.Body
	}

	for _, pl in ipairs(Players:GetPlayers()) do
		if pl == player then continue end
		replicationRemote:FireClient(pl, serverReplication, hit)
	end
end

return module
