--!strict

local module = {}
local funcs = {}

-- IMPORTS
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local GunFacade = require(CombatSystemsShared.GunSystem.GunFacade)
local GunSystemConfig = require(CombatSystemsShared.GunSystem.GunSystemConfig)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local RigUtil = require(ServerScriptService.CombatSystemsServer.Platform.RigUtil)

-- FINALS
local log = Logger.new("GunRigService")

-- STATE
local lifetime: ApplicationService.Scope

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	lifetime = scope
end

function module.start(scope: ApplicationService.Scope)
	funcs.startupRigGuns()
end

function module.rigGuns(instance: Instance)
	for _, descendant: Instance in instance:GetDescendants() do
		module.rigGun(descendant)
	end
end

function module.rigGun(instance: Instance)
	if not instance:IsA("Tool") or not GunFacade.validateGun(instance) then return end
	local gunInfo: GunFacade.GunInfo = GunFacade.parseGunInfo(instance)

	local soundConfig = gunInfo.Config.DecorConfig.SoundsConfig
	RigUtil.attachSound(lifetime, "Fire", soundConfig.FireSound, gunInfo.FiringPoint)
	RigUtil.attachSound(lifetime, "Reload", soundConfig.ReloadSound, gunInfo.AnimPart)
end

-- INTERNAL FUNCTIONS
function funcs.startupRigGuns()
	for _, tagged: Instance in ipairs(CollectionService:GetTagged(GunSystemConfig.RigGunsTag)) do
		log:debug("Rigging guns in {}", tagged.Name)
		module.rigGuns(tagged)
	end

	log:debug("Gun rigging done")
end

return module
