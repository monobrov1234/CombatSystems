--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local MunitionRayHitInfo = require(ReplicatedStorage.CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionServerFacade = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)

-- TYPES
export type ExplosionHitInfo = {
	Part: BasePart,
	ClosestBoundsDistance: number,
}
export type ExplosionHits = { ExplosionHitInfo }

-- PUBLIC API
module.DirectHit = Signal.new() :: Signal.Event<MunitionServerFacade.RayInfo, MunitionRayHitInfo.CommonFull>
module.ExplosionHit = Signal.new() :: Signal.Event<MunitionServerFacade.RayInfo, MunitionRayHitInfo.CommonFull, ExplosionHits>

return module
