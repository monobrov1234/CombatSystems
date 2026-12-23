--!strict

local module = {}

-- TYPES
export type Common = {
	HitPos: Vector3,
	Hit: BasePart?
}
export type CommonFull = {
	HitPos: Vector3,
	Hit: BasePart
}

return module
