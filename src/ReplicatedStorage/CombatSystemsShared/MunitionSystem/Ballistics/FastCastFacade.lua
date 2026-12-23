--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FastCastRedux = require(ReplicatedStorage.CombatSystemsShared.Libs.FastCastRedux)
local FastCastTypes = require(ReplicatedStorage.CombatSystemsShared.Libs.FastCastRedux.TypeDefinitions)

-- TYPES
export type ActiveCast = FastCastTypes.ActiveCast
export type FastCastBehavior = FastCastTypes.FastCastBehavior
type Connection = { Disconnect: (Connection) -> () }
type Event<Args...> = { Connect: (Event<Args...>, (Args...) -> ()) -> Connection }
export type Caster = {
	RayHit: Event<ActiveCast, RaycastResult, Vector3, BasePart?>,
	LengthChanged: Event<ActiveCast, Vector3, Vector3, number, Vector3, BasePart?>,
	CastTerminating: Event<ActiveCast>,
	Fire: (Caster, Vector3, Vector3, Vector3 | number, FastCastBehavior) -> ActiveCast,
}

-- PUBLIC API
module.newBehavior = FastCastRedux.newBehavior

function module.new(): Caster
	return (FastCastRedux.new() :: unknown) :: Caster
end

return module
