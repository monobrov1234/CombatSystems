--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TableInheritUtil = require(ReplicatedStorage.CombatSystemsShared.Utils.TableInheritUtil)

-- IMPORTS INTERNAL
local defaultConfig = require(script.Parent.Parent.Configs.Default.DefaultConfig)

-- ROBLOX OBJECTS
local turretConfigs = ReplicatedStorage.CombatSystemsShared.TurretSystem.Configs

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

function module.getConfig(turretName: string): DefaultType
	return funcs.getConfigs()[turretName]
end

-- INTERNAL FUNCTIONS
function funcs.getConfigs(): Configs
	if cache then return cache end
	local configs: Configs = {}
	local defaults = table.clone(defaultConfig)
	local coaxFolder = turretConfigs:FindFirstChild("Coax")
	local coaxConfig = coaxFolder and coaxFolder:FindFirstChild("Tank 7.62mm")
	if coaxConfig and coaxConfig:IsA("ModuleScript") then
		defaults.GunConfig = table.clone(defaultConfig.GunConfig)
		defaults.GunConfig.CoaxConfig = require(coaxConfig) :: typeof(defaultConfig.GunConfig.CoaxConfig)
	end

	for _, config in ipairs(turretConfigs:GetDescendants()) do
		if not config:IsA("ModuleScript") or config:IsDescendantOf(turretConfigs.Default) then continue end
		assert(not configs[config.Name], "Duplicate config: " .. config.Name)
		configs[config.Name] = TableInheritUtil.inheritConfig({ require(config) :: { [string]: unknown }, defaults :: { [string]: unknown } })
	end

	cache = configs
	return configs
end

return module
