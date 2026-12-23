--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MunitionRayHitInfo = require(ReplicatedStorage.CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)

-- IMPORTS INTERNAL
local RayTypeService = require(script.Parent.Parent.Internal.RayTypeService)

-- PUBLIC API
module.FireMunition = Signal.new() :: Signal.Event<RayTypeService.RayInfo>
module.PreHit = Signal.new() :: Signal.Event<RayTypeService.RayInfo, MunitionRayHitInfo.CommonFull>

return module
