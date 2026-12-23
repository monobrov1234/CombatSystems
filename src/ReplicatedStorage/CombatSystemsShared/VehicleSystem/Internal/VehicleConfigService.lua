--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TableInheritUtil = require(ReplicatedStorage.CombatSystemsShared.Utils.TableInheritUtil)

-- IMPORTS INTERNAL
local defaultConfig = require(script.Parent.Parent.Configs.Default.DefaultConfig)

-- ROBLOX OBJECTS
local configsFolder = ReplicatedStorage.CombatSystemsShared.VehicleSystem.Configs
local defaultConfigs = configsFolder.Default
local defaultConfigScript = defaultConfigs.DefaultConfig

-- TYPES
export type NormalConfig = typeof(defaultConfig) & typeof(require(script.Parent.Parent.Configs.Default.DefaultNormalConfig))
export type TrackedConfig = typeof(defaultConfig) & typeof(require(script.Parent.Parent.Configs.Default.DefaultTrackedConfig))
export type DefaultType = typeof(defaultConfig)
type Override = { ConfigType: string, [string]: unknown }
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

function module.getConfig(vehicle: Model): DefaultType?
	return funcs.getConfigs()[vehicle.Name]
end

-- INTERNAL FUNCTIONS
function funcs.getConfigs(): Configs
	if cache then return cache end
	local configs: Configs = {}
	local typeConfigs = {} :: { [string]: Override }
	for _, child: Instance in ipairs(defaultConfigs:GetChildren()) do
		if child == defaultConfigScript then continue end
		assert(child:IsA("ModuleScript"))
		local config = require(child) :: Override
		assert(not typeConfigs[config.ConfigType], "Duplicate vehicle type: " .. config.ConfigType)
		typeConfigs[config.ConfigType] = config
	end
	for _, descendant: Instance in ipairs(configsFolder:GetDescendants()) do
		if not descendant:IsA("ModuleScript") then continue end
		if descendant:IsDescendantOf(defaultConfigs) then continue end

		local config = require(descendant) :: Override
		local typeConfig = typeConfigs[config.ConfigType]
		assert(typeConfig, "Invalid ConfigType for vehicle config " .. descendant.Name)

		assert(not configs[descendant.Name], "Duplicate config: " .. descendant.Name)
		configs[descendant.Name] = TableInheritUtil.inheritConfig({ config, typeConfig, defaultConfig :: { [string]: unknown } }) :: DefaultType
	end

	cache = configs
	return configs
end

return module
