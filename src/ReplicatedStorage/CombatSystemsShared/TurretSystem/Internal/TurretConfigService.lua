--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TableInheritUtil = require(ReplicatedStorage.CombatSystemsShared.Utils.TableInheritUtil)

-- ROBLOX OBJECTS
local turretConfigs = ReplicatedStorage.CombatSystemsShared.TurretSystem.Configs

-- TYPES
export type DefaultType = typeof(require(script.Parent.Parent.Configs.Default.DefaultConfig))
type Configs = { [string]: DefaultType }

-- STATE
local cache: Configs?

-- PUBLIC API
function module.init()
	funcs.getConfigs()
end

function module.getConfig(turretName: string): DefaultType
	return funcs.getConfigs()[turretName]
end

-- INTERNAL FUNCTIONS
function funcs.getConfigs(): Configs
	if cache then return cache end
	local configs: Configs = {}
	local defaultConfig = require(script.Parent.Parent.Configs.Default.DefaultConfig)
	for _, config in ipairs(turretConfigs:GetDescendants()) do
		if not config:IsA("ModuleScript") then continue end
		configs[config.Name] = TableInheritUtil.inheritConfig({ require(config) :: { [string]: unknown }, defaultConfig :: { [string]: unknown } })
	end

	cache = configs
	return configs
end

return module
