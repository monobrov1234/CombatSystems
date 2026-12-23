--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MunitionRayHitInfo = require(ReplicatedStorage.CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)

-- IMPORTS INTERNAL
local MunitionTypes = require(script.Parent.Parent.Internal.MunitionTypes)

-- PUBLIC API
module.PreFire = Signal.new() :: Signal.Event<MunitionTypes.RayInfo>
module.RayFired = Signal.new() :: Signal.Event<MunitionTypes.RayInfo>
module.RaySegmentReached = Signal.new() :: Signal.Event<MunitionTypes.RayInfo, MunitionTypes.RaySegmentInfo>
module.RayEnded = Signal.new() :: Signal.Event<MunitionTypes.RayInfo, MunitionRayHitInfo.Common>

return module
