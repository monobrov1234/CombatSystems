--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TableInheritUtil = require(ReplicatedStorage.CombatSystemsShared.Utils.TableInheritUtil)

-- IMPORTS INTERNAL
local VehicleSpawnerConfigTemplate = require(script.Parent.Parent.VehicleSpawnerConfig.Config)

-- TYPES
export type DefaultType = typeof(VehicleSpawnerConfigTemplate)

-- STATE
local spawnerConfigCache = setmetatable({}, { __mode = "k" }) :: { [BasePart]: DefaultType }

-- PUBLIC API
function module.destroy()
	table.clear(spawnerConfigCache)
end

function module.parseSpawnerConfig(spawner: BasePart): DefaultType
	if not spawnerConfigCache[spawner] then
		local configModule = spawner:FindFirstChild("Config")
		assert(configModule and configModule:IsA("ModuleScript"), "Spawner config not found")
		local config = TableInheritUtil.inheritConfig({ require(configModule) :: { [string]: unknown }, VehicleSpawnerConfigTemplate :: { [string]: unknown } }) :: typeof(VehicleSpawnerConfigTemplate)
		config.EnabledColor = spawner.Color
		spawnerConfigCache[spawner] = config
	end

	return spawnerConfigCache[spawner]
end

return module
