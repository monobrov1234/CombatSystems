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
local MunitionFacade = require(CombatSystemsShared.MunitionSystem.MunitionFacade)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionRayInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayInfo)
local MunitionServerFacade = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)

-- ROBLOX OBJECTS
local fireMunitionBallisticRemote = CombatSystemsShared.MunitionSystem.Events.Core.ClientToServer.FireMunitionBallistic
local verifyHitBallisticRemote = CombatSystemsShared.MunitionSystem.Events.Core.ClientToServer.VerifyHitBallistic
local replicationBallisticRemote = CombatSystemsShared.MunitionSystem.Events.Core.ServerToClient.ReplicateFireMunitionBallistic

-- TYPES
type RayCacheInfo = {
	Ray: MunitionServerFacade.RayInfo,
	CreationTime: number,
}

-- FINALS
local log: Logger.SelfObject = Logger.new("FastcastBallisticHandlerServer")

local RAY_LIFETIME = 10

-- STATE
local rayCache: { [string]: RayCacheInfo } = {}

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(fireMunitionBallisticRemote.OnServerEvent, funcs.handleFireMunitionBallistic)
	scope.listen(verifyHitBallisticRemote.OnServerEvent, funcs.handleVerifyHitBallistic)
end

function module.start(scope: ApplicationService.Scope)
	scope.every(0.5, funcs.removeExpiredRays)
end

function module.destroy()
	table.clear(rayCache)
end

-- INTERNAL FUNCTIONS
function funcs.handleFireMunitionBallistic(player: Player, rayRequest: MunitionRayInfo.ClientRequest)
	MunitionServerFacade.validatePlayerRayRequest(player, rayRequest)
	local rayInfoNonValid: MunitionServerFacade.RayInfoNonValid = MunitionServerFacade.convertPlayerRayInfoToNonValid(player, rayRequest)

	local config: MunitionFacade.DefaultType = rayInfoNonValid.MunitionConfig
	assert(config.EnableBallistics) -- smoke check: ballistic munitions must have ballistics enabled
	assert(not rayCache[rayRequest.RayId]) -- check if that ray id already exists

	local serverRay: MunitionServerFacade.RayInfo = MunitionServerFacade.validateRayFire(rayInfoNonValid)

	MunitionServerFacade.processMunitionFire(serverRay)
	rayCache[rayRequest.RayId] = {
		Ray = serverRay,
		CreationTime = os.clock(),
	}

	local replicatedRay: MunitionRayInfo.ServerReplication = {
		Player = player,
		Team = player.Team,
		RayId = rayRequest.RayId,
		MunitionName = config.MunitionName,
		Origin = rayRequest.Origin,
		Body = rayRequest.Body
	}

	for _, pl in ipairs(Players:GetPlayers()) do
		if pl == player then continue end
		replicationBallisticRemote:FireClient(pl, replicatedRay)
	end

	log:trace("Saved & Replicated munition {} rayId {}", config.MunitionName, rayRequest.RayId)
end

function funcs.handleVerifyHitBallistic(player: Player, rayId: string, hit: MunitionRayHitInfo.Common)
	if not hit.Hit then return end -- TODO

	assert(typeof(rayId) == "string")
	MunitionServerFacade.validatePlayerRayHit(player, hit)

	local cached: RayCacheInfo = rayCache[rayId]
	assert(cached and cached.Ray.Player == player)
	rayCache[rayId] = nil

	MunitionServerFacade.validateRayHit(cached.Ray, hit)

	MunitionServerFacade.processMunitionHit(cached.Ray, hit)

	log:trace("Verify hit called for munition {} rayId {}", cached.Ray.MunitionConfig.MunitionName, rayId)
end

function funcs.removeExpiredRays()
	local now = os.clock()
	for rayId, info in pairs(rayCache) do
		if now - info.CreationTime > RAY_LIFETIME then
			rayCache[rayId] = nil
		end
	end
end

return module
