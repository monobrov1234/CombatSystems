--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MunitionFacade = require(ReplicatedStorage.CombatSystemsShared.MunitionSystem.MunitionFacade)
local MunitionRayInfo = require(ReplicatedStorage.CombatSystemsShared.MunitionSystem.Types.MunitionRayInfo)

-- TYPES
export type FireMunitionInfo = {
	MunitionName: string,
	Origin: BasePart,
	DirectionVec: Vector3,
	RaycastParams: RaycastParams?,
	SpreadYawDeg: number,
	SpreadPitchDeg: number
}
export type RayInfo = {
	Player: Player?,
	Team: Team?,
	RayId: string,
	MunitionConfig: MunitionFacade.DefaultType,
	Origin: BasePart?,
	Body: MunitionRayInfo.Common,
	RaycastParams: RaycastParams?
}
export type RaySegmentInfo = {
	OriginPos: Vector3,
	DirectionVec: Vector3,
	Length: number
}

return module
