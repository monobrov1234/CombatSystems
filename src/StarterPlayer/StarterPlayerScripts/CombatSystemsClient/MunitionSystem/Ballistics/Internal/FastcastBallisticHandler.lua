--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local MunitionSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local FastCastFacade = require(CombatSystemsShared.MunitionSystem.Ballistics.FastCastFacade)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local MunitionClientFacade = require(MunitionSystem.Platform.MunitionClientFacade)
local MunitionEvents = require(MunitionSystem.Platform.Events.MunitionEvents)
local MunitionFacade = require(CombatSystemsShared.MunitionSystem.MunitionFacade)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionRayInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayInfo)
local MunitionSystemConfig = require(CombatSystemsShared.MunitionSystem.MunitionSystemConfig)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player
local fireMunitionBallisticRemote = CombatSystemsShared.MunitionSystem.Events.Core.ClientToServer.FireMunitionBallistic
local verifyHitBallisticRemote = CombatSystemsShared.MunitionSystem.Events.Core.ClientToServer.VerifyHitBallistic
local replicationBallisticRemote = CombatSystemsShared.MunitionSystem.Events.Core.ServerToClient.ReplicateFireMunitionBallistic

-- FINALS
local log: Logger.SelfObject = Logger.new("FastcastBallisticHandlerClient")
local caster = FastCastFacade.new()

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(FastCastFacade.adapt(caster.RayHit), funcs.handleBallisticRayHit)
	scope.listen(FastCastFacade.adapt(caster.CastTerminating), funcs.handleBallisticRayTerminated)
	scope.listen(FastCastFacade.adapt(caster.LengthChanged), funcs.handleBallisticRayUpdated)
	scope.listen(replicationBallisticRemote.OnClientEvent, funcs.handleReplicationBallistic)
	scope.listen(MunitionEvents.PreFire, funcs.fireMunitionBallistic)
end

-- INTERNAL FUNCTIONS
function funcs.fireMunitionBallistic(ray: MunitionClientFacade.RayInfo)
	local config = ray.MunitionConfig
	if not config.EnableBallistics then return end

	assert(ray.Origin)
	log:trace("Fastcast-Firing munition {} with rayId {}", ray.MunitionConfig.MunitionName, ray.RayId)

	local initOrigin: Vector3 = ray.Body.InitOriginPos
	local initDir: Vector3 = ray.Body.InitDirection

	local castBehavior = funcs.newBehavior(ray)
	local projectile = caster:Fire(initOrigin, initDir, initDir * config.BallisticConfig.Speed, castBehavior) :: FastCastFacade.ActiveCast
	projectile.UserData = { RayInfo = ray }

	local rayClientRequest: MunitionRayInfo.ClientRequest = {
		RayId = ray.RayId,
		MunitionName = ray.MunitionConfig.MunitionName,
		Origin = ray.Origin,
		Body = ray.Body
	}

	fireMunitionBallisticRemote:FireServer(rayClientRequest)
	MunitionClientFacade.processFireMunition(ray)
end

function funcs.handleReplicationBallistic(ray: MunitionRayInfo.ServerReplication)
	if ray.Player then
		log:trace("Handling replication ballistic event from player {}", ray.Player.Name)
	end

	local resolvedConfig: MunitionFacade.DefaultType? = MunitionFacade.getConfig(ray.MunitionName)
	assert(resolvedConfig)

	local resolvedRayInfo: MunitionClientFacade.RayInfo = {
		RayId = ray.RayId,
		MunitionConfig = resolvedConfig,
		Origin = ray.Origin,
		Body = ray.Body
	}

	local castBehavior = funcs.newBehavior(resolvedRayInfo)
	local initOrigin: Vector3 = ray.Body.InitOriginPos
	local initDir: Vector3 = ray.Body.InitDirection
	local modifiedBulletSpeed = (initDir * resolvedConfig.BallisticConfig.Speed)
	local projectile = caster:Fire(initOrigin, initDir, modifiedBulletSpeed, castBehavior) :: FastCastFacade.ActiveCast
	projectile.UserData = { RayInfo = resolvedRayInfo }

	MunitionClientFacade.processFireMunition(resolvedRayInfo)
end

function funcs.handleBallisticRayUpdated(cast: FastCastFacade.ActiveCast, segmentOrigin: Vector3, segmentDirection: Vector3, length: number, segmentVelocity: Vector3, cosmeticBulletObject: BasePart?)
	MunitionClientFacade.processRaySegment(cast.UserData.RayInfo :: MunitionClientFacade.RayInfo, {
		OriginPos = segmentOrigin,
		DirectionVec = segmentDirection,
		Length = length
	})
end

function funcs.handleBallisticRayHit(cast: FastCastFacade.ActiveCast, raycastResult: RaycastResult, segmentVelocity: Vector3, cosmeticBulletObject: BasePart?)
	local hitPos: Vector3 = raycastResult.Position
	local hit = raycastResult.Instance :: BasePart?
	cast.UserData.HitPos = hitPos
	cast.UserData.Hit = hit
end

function funcs.handleBallisticRayTerminated(cast: FastCastFacade.ActiveCast)
	local ray = cast.UserData.RayInfo :: MunitionClientFacade.RayInfo
	local rayHit: MunitionRayHitInfo.Common = {
		HitPos = cast.UserData.HitPos or ray.Body.InitOriginPos + (ray.Body.InitDirection * ray.MunitionConfig.MaxDistance),
		Hit = cast.UserData.Hit :: BasePart?,
	}

	if ray.Player == player then
		verifyHitBallisticRemote:FireServer(ray.RayId, rayHit)
		log:trace("Acknowledged server about ballistic ray hit {} rayId {}", ray.MunitionConfig.MunitionName, ray.RayId)
	end

	MunitionClientFacade.processRayEnd(ray, rayHit)
end

function funcs.newBehavior(rayInfo: MunitionClientFacade.RayInfo): FastCastFacade.FastCastBehavior
	local config = rayInfo.MunitionConfig
	local castBehavior = FastCastFacade.newBehavior()
	castBehavior.MaxDistance = config.MaxDistance
	castBehavior.Acceleration = config.BallisticConfig.Gravity
	castBehavior.HighFidelitySegmentSize = config.BallisticConfig.HighFidelitySegmentSize
	castBehavior.RaycastParams = rayInfo.RaycastParams
	castBehavior.CosmeticBulletContainer = MunitionSystemConfig.ProjectileFolder
	return castBehavior
end

return module
