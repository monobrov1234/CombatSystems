--!strict

local module = {}

-- IMPORTS
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local MunitionFacade = require(CombatSystemsShared.MunitionSystem.MunitionFacade)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)

-- IMPORTS INTERNAL
local MunitionTypes = require(script.Parent.MunitionTypes)
local MunitionEvents = require(script.Parent.Parent.Events.MunitionEvents)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player

-- TYPES
export type FireMunitionInfo = MunitionTypes.FireMunitionInfo
export type RayInfo = MunitionTypes.RayInfo
export type RaySegmentInfo = MunitionTypes.RaySegmentInfo

-- FINALS
local _log: Logger.SelfObject = Logger.new("MunitionController")

-- PUBLIC API
function module.fireMunition(info: FireMunitionInfo)
	local config = MunitionFacade.getConfig(info.MunitionName)
	assert(config, "Munition " .. info.MunitionName .. " doesn't have config")

	if info.SpreadYawDeg > 0 or info.SpreadPitchDeg > 0 then
		local yaw = (math.random() - 0.5) * 2 * math.rad(info.SpreadYawDeg)
		local pitch = (math.random() - 0.5) * 2 * math.rad(info.SpreadPitchDeg)
		local originPos = info.Origin.Position
		local cf = CFrame.lookAt(originPos, originPos + info.DirectionVec)
		cf = cf * CFrame.Angles(0, yaw, 0)
		cf = cf * CFrame.Angles(pitch, 0, 0)
		info.DirectionVec = cf.LookVector
	end

	local ray: RayInfo = {
		Player = player,
		Team = player.Team,
		RayId = HttpService:GenerateGUID(),
		MunitionConfig = config,
		Origin = info.Origin,
		Body = {
			InitOriginPos = info.Origin.Position,
			InitDirection = info.DirectionVec,
		},
		RaycastParams = info.RaycastParams,
	}
	MunitionEvents.PreFire:fire(ray)
end

function module.processFireMunition(ray: RayInfo)
	MunitionEvents.RayFired:fire(ray)
end

function module.processRaySegment(ray: RayInfo, segment: RaySegmentInfo)
	MunitionEvents.RaySegmentReached:fire(ray, segment)
end

function module.processRayEnd(ray: RayInfo, hit: MunitionRayHitInfo.Common)
	MunitionEvents.RayEnded:fire(ray, hit)
end

return module
