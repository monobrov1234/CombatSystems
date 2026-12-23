--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local DestructibleFacade = require(CombatSystemsShared.MunitionSystem.Destructible.DestructibleFacade)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionServerFacade = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)
local Signal = require(CombatSystemsShared.Utils.Signal)

-- TYPES
export type ObjectHitInfo = {
	Object: DestructibleFacade.SelfObject,
	Armor: DestructibleFacade.ArmorInfo,
	Damage: number,
}

-- PUBLIC API
module.ObjectHit = Signal.new() :: Signal.Event<MunitionServerFacade.RayInfo, MunitionRayHitInfo.CommonFull, ObjectHitInfo>

return module
