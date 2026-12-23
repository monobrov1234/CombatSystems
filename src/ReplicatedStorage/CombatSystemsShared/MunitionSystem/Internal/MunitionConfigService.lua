--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TableInheritUtil = require(ReplicatedStorage.CombatSystemsShared.Utils.TableInheritUtil)

-- IMPORTS INTERNAL
local defaultConfig = require(script.Parent.Parent.Configs.Default.DefaultConfig)

-- ROBLOX OBJECTS
local munitionConfigs = ReplicatedStorage.CombatSystemsShared.MunitionSystem.Configs

-- TYPES
export type DefaultType = typeof(defaultConfig)
type Configs = { [string]: DefaultType }

-- STATE
local cache: Configs?

-- PUBLIC API
function module.init()
	funcs.getConfigs()
end

function module.destroy()
	cache = nil
end

function module.getConfig(munitionName: string): DefaultType
	return funcs.getConfigs()[munitionName]
end

function module.getDefaultConfig()
	return defaultConfig
end

-- INTERNAL FUNCTIONS
function funcs.getConfigs(): Configs
	if cache then return cache end
	local configs: Configs = {}
	for _, config: Instance in ipairs(munitionConfigs:GetDescendants()) do
		if not config:IsA("ModuleScript") then continue end
		if config:FindFirstAncestorOfClass("ModuleScript") then continue end
		if config == munitionConfigs.Default.DefaultConfig then continue end
		assert(not configs[config.Name], "Duplicate config: " .. config.Name)
		configs[config.Name] = TableInheritUtil.inheritConfig({ require(config) :: { [string]: unknown }, defaultConfig :: { [string]: unknown } })
		configs[config.Name].MunitionName = config.Name
	end

	cache = configs
	return configs
end

return module
