--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local MunitionSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local MunitionClientFacade = require(MunitionSystem.Platform.MunitionClientFacade)
local MunitionEvents = require(MunitionSystem.Platform.Events.MunitionEvents)
local MunitionFacade = require(CombatSystemsShared.MunitionSystem.MunitionFacade)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionRayInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayInfo)

-- ROBLOX OBJECTS
local fireMunitionRemote = CombatSystemsShared.MunitionSystem.Events.Core.ClientToServer.FireMunition
local replicationRemote = CombatSystemsShared.MunitionSystem.Events.Core.ServerToClient.ReplicateFireMunition

-- FINALS
local log: Logger.SelfObject = Logger.new("RaycastBallisticHandlerClient")

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(replicationRemote.OnClientEvent, funcs.handleReplicationRaycast)
	scope.listen(MunitionEvents.PreFire, funcs.fireMunitionRaycast)
end

-- INTERNAL FUNCTIONS
function funcs.fireMunitionRaycast(ray: MunitionClientFacade.RayInfo)
	local config = ray.MunitionConfig
	if config.EnableBallistics then return end

	assert(ray.Origin)
	log:trace("Raycast-Firing munition {} with rayId {}", ray.MunitionConfig.MunitionName, ray.RayId)

	local initOrigin: Vector3 = ray.Body.InitOriginPos
	local initDir: Vector3 = ray.Body.InitDirection
	local result: RaycastResult? = workspace:Raycast(initOrigin, initDir * config.MaxDistance, ray.RaycastParams)

	local rayRequest: MunitionRayInfo.ClientRequest = {
		RayId = ray.RayId,
		MunitionName = ray.MunitionConfig.MunitionName,
		Origin = ray.Origin,
		Body = ray.Body
	}
	local rayHit: MunitionRayHitInfo.Common = {
		HitPos = result and result.Position or initOrigin + initDir * config.MaxDistance,
		Hit = result and result.Instance :: BasePart?
	}

	fireMunitionRemote:FireServer(rayRequest, rayHit)

	MunitionClientFacade.processFireMunition(ray)
	MunitionClientFacade.processRaySegment(ray, {
		OriginPos = initOrigin,
		DirectionVec = initDir,
		Length = config.MaxDistance
	})
	MunitionClientFacade.processRayEnd(ray, rayHit)
end

function funcs.handleReplicationRaycast(ray: MunitionRayInfo.ServerReplication, hit: MunitionRayHitInfo.Common)
	if ray.Player then
		log:trace("Handling replication raycast event from player {}", ray.Player.Name)
	end

	local resolvedConfig: MunitionFacade.DefaultType? = MunitionFacade.getConfig(ray.MunitionName)
	assert(resolvedConfig)

	local transformedClientRay: MunitionClientFacade.RayInfo = {
		Player = ray.Player,
		Team = ray.Team,
		RayId = ray.RayId,
		MunitionConfig = resolvedConfig,
		Origin = ray.Origin,
		Body = ray.Body
	}

	MunitionClientFacade.processFireMunition(transformedClientRay)
	MunitionClientFacade.processRaySegment(transformedClientRay, {
		OriginPos = ray.Body.InitOriginPos,
		DirectionVec = ray.Body.InitDirection,
		Length = (hit.HitPos - ray.Body.InitOriginPos).Magnitude
	})
	MunitionClientFacade.processRayEnd(transformedClientRay, hit)
end

return module
