--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local FastCastFacade = require(CombatSystemsShared.MunitionSystem.Ballistics.FastCastFacade)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local MunitionServerFacade = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)

-- IMPORTS INTERNAL
local ServerFireEvents = require(script.Parent.Parent.Events.ServerFireEvents)

-- FINALS
local _log: Logger.SelfObject = Logger.new("FastcastFireHandlerServer")
local caster = FastCastFacade.new()

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(FastCastFacade.adapt(caster.RayHit), funcs.handleBallisticRayHit)
	scope.listen(ServerFireEvents.PreFire, funcs.handlePreFire)
end

-- INTERNAL FUNCTIONS
function funcs.handlePreFire(ray: MunitionServerFacade.RayInfo)
	if not ray.MunitionConfig.EnableBallistics then return end
	local projectile = caster:Fire(ray.Origin.Position, ray.Body.InitDirection, ray.Body.InitDirection * ray.MunitionConfig.MaxDistance, funcs.newBehavior(ray))
	projectile.UserData = { RayInfo = ray }
	MunitionServerFacade.processMunitionFire(ray)
end

function funcs.handleBallisticRayHit(cast: FastCastFacade.ActiveCast, raycastResult: RaycastResult, segmentVelocity: Vector3, cosmeticBulletObject: BasePart?)
	local ray = cast.UserData.RayInfo :: MunitionServerFacade.RayInfo
	local hitPos: Vector3 = raycastResult.Position
	local hit = raycastResult.Instance :: BasePart?

	MunitionServerFacade.processMunitionHit(ray, {
		HitPos = hitPos,
		Hit = hit
	})
end

function funcs.newBehavior(rayInfo: MunitionServerFacade.RayInfo): FastCastFacade.FastCastBehavior
	local config = rayInfo.MunitionConfig
	local castBehavior = FastCastFacade.newBehavior()
	castBehavior.MaxDistance = config.MaxDistance
	castBehavior.Acceleration = config.BallisticConfig.Gravity
	castBehavior.HighFidelitySegmentSize = config.BallisticConfig.HighFidelitySegmentSize
	castBehavior.RaycastParams = rayInfo.RaycastParams
	return castBehavior
end

return module
