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

function module.subscribe<Args...>(event: Event<Args...>, callback: (Args...) -> ()): () -> ()
	local connection = event:Connect(callback)
	return function()
		connection:Disconnect()
	end
end

function module.adapt<Args...>(event: Event<Args...>): ((Args...) -> ()) -> () -> ()
	return function(callback)
		return module.subscribe(event, callback)
	end
end

return module
