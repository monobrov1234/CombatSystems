--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local GunFacade = require(CombatSystemsShared.GunSystem.GunFacade)
local GunServerFacade = require(ServerScriptService.CombatSystemsServer.GunSystem.Platform.GunServerFacade)
local MunitionServerFacade = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)
local MunitionSystemConfig = require(CombatSystemsShared.MunitionSystem.MunitionSystemConfig)

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	scope.add(MunitionServerFacade.registerFireValidator(funcs.validateGunFire))
end

-- INTERNAL FUNCTIONS
function funcs.validateGunFire(ray: MunitionServerFacade.RayInfoNonValid): RaycastParams?
	if not ray.Player then return nil end
	local character = ray.Player.Character
	if not character then return nil end

	local tool: Tool? = character:FindFirstChildOfClass("Tool")
	if not tool or not GunFacade.validateGun(tool) then return nil end

	assert(ray.Origin:IsDescendantOf(tool))

	local state = GunServerFacade.getGunState(tool)
	assert(state)
	assert(state.SharedState.MagSize > 0)

	local gunInfo = GunFacade.parseGunInfo(tool)
	assert(gunInfo.Config.AmmoType == ray.MunitionConfig.MunitionName)

	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = { character, tool, MunitionSystemConfig.ProjectileFolder }
	return raycastParams
end

return module
