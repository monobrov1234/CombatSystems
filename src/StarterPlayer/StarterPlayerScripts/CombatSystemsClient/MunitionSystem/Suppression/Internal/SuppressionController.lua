--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local MunitionSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local CharacterFacade = require(script.Parent.Parent.Parent.Parent.Platform.CharacterFacade)
local MunitionClientFacade = require(MunitionSystem.Platform.MunitionClientFacade)
local MunitionEvents = require(MunitionSystem.Platform.Events.MunitionEvents)
local MunitionFacade = require(CombatSystemsShared.MunitionSystem.MunitionFacade)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionRayInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayInfo)

-- IMPORTS INTERNAL
local SuppressUtil = require(script.Parent.SuppressUtil)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player

-- FINALS
local MAX_DISTANCE = 24

-- STATE
local humanoid: Humanoid
local rootPart: BasePart

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	CharacterFacade.observe(scope, funcs.handleCharacterAdded)
end

-- INTERNAL FUNCTIONS
function funcs.handleCharacterAdded(character: Model, scope: ApplicationService.Scope)
	humanoid = character:WaitForChild("Humanoid") :: Humanoid
	rootPart = character:WaitForChild("HumanoidRootPart") :: BasePart

	-- SUBSCRIPTIONS
	scope.listen(MunitionEvents.RaySegmentReached, funcs.handleRaySegmentReached)
	scope.listen(MunitionEvents.RayEnded, funcs.handleRayEnded)
end

function funcs.handleRaySegmentReached(ray: MunitionClientFacade.RayInfo, segment: MunitionClientFacade.RaySegmentInfo)
	if ray.Player == player then return end
	if not ray.MunitionConfig.CanSuppress then return end

	local distance = funcs.distanceFromRay(rootPart.Position, ray.Body, segment)
	funcs.suppress(ray.Team, ray.MunitionConfig, distance, true)
end

function funcs.handleRayEnded(ray: MunitionClientFacade.RayInfo, hit: MunitionRayHitInfo.Common)
	if ray.Player == player then return end
	if not ray.MunitionConfig.CanSuppressImpact then return end

	if hit.Hit then
		local distance = (rootPart.Position - hit.HitPos).Magnitude
		funcs.suppress(ray.Team, ray.MunitionConfig, distance, false)
	end
end

function funcs.suppress(shooterTeam: Team?, munitionConfig: MunitionFacade.DefaultType, distance: number, trailEvent: boolean)
	if shooterTeam and shooterTeam == player.Team then return end -- TEAMMATE CHECK
	if humanoid.SeatPart and humanoid.SeatPart:IsA("VehicleSeat") then return end
	if distance > MAX_DISTANCE then return end

	local suppressionConfig = munitionConfig.SuppressionConfig
	if suppressionConfig.EnableTense then
		local tenseConfig = suppressionConfig.TenseConfig
		SuppressUtil.drawTense(distance, MAX_DISTANCE, tenseConfig.StayTime, tenseConfig.TransparencyMultiplier, tenseConfig.FadeOutTimeMultiplier)
	end

	if suppressionConfig.EnableCameraShake then
		local shakeConfig: SuppressUtil.ShakeConfig?
		if trailEvent then
			shakeConfig = suppressionConfig.TrailCameraShakeConfig :: SuppressUtil.ShakeConfig?
		else
			shakeConfig = suppressionConfig.ImpactCameraShakeConfig :: SuppressUtil.ShakeConfig?
		end

		if shakeConfig then SuppressUtil.shakeCamera(distance, MAX_DISTANCE, shakeConfig :: SuppressUtil.ShakeConfig) end
	end
end

function funcs.distanceFromRay(targetPos: Vector3, ray: MunitionRayInfo.Common, segment: MunitionClientFacade.RaySegmentInfo): number
	if ray.InitDirection.Magnitude == 0 then return math.huge end

	local dir: Vector3 = ray.InitDirection.Unit
	local rayEnd: Vector3 = ray.InitOriginPos + dir * segment.Length
	local AP: Vector3 = targetPos - ray.InitOriginPos
	local AB: Vector3 = rayEnd - ray.InitOriginPos
	local abLengthSquared: number = AB:Dot(AB)
	if abLengthSquared == 0 then return (targetPos - ray.InitOriginPos).Magnitude end

	local t: number = AP:Dot(AB) / abLengthSquared
	t = math.clamp(t, 0, 1)

	local closestPoint: Vector3 = ray.InitOriginPos + AB * t
	local distance: number = (targetPos - closestPoint).Magnitude
	return distance
end

return module
