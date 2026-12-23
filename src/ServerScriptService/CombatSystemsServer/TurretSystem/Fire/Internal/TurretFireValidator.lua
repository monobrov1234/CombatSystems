--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local MunitionServerFacade = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)
local MunitionSystemConfig = require(CombatSystemsShared.MunitionSystem.MunitionSystemConfig)
local TurretFacade = require(CombatSystemsShared.TurretSystem.TurretFacade)
local TurretServerFacade = require(ServerScriptService.CombatSystemsServer.TurretSystem.Platform.TurretServerFacade)

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	scope.add(MunitionServerFacade.registerFireValidator(funcs.validateTurretFire))
end

-- INTERNAL FUNCTIONS
function funcs.validateTurretFire(rayInfo: MunitionServerFacade.RayInfoNonValid): RaycastParams?
	if not rayInfo.Player then return nil end -- should have player to get a turret he is manning

	local turretInfo: TurretFacade.TurretInfo? = TurretServerFacade.getPlayerCurrentTurret(rayInfo.Player)
	if not turretInfo then return nil end -- turret not found, skip validation
	local turretConfig: TurretFacade.DefaultType = turretInfo.TurretConfig
	local munitionName = rayInfo.MunitionConfig.MunitionName

	assert(rayInfo.Origin:IsDescendantOf(turretInfo.TurretModel))

	local player: Player = rayInfo.Player
	assert(player.Character)

	local state = TurretServerFacade.getTurretState(turretInfo)
	assert(state) -- should not happen, if happens it means that setTurretView in TurretService was not called by some reason

	if state.UsingMainGun then
		local ok = false
		for _, data in ipairs(turretConfig.GunConfig.AmmoTypes) do
			if data.name == munitionName then
				ok = true
				break
			end
		end
		assert(ok)
	else
		assert(turretConfig.GunConfig.CoaxConfig.AmmoType == munitionName)
	end

	if state.UsingMainGun then
		assert(state.ClipSizeStorage[munitionName] > 0)
	else
		assert(state.CoaxClipSize > 0)
	end

	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude

	local filterDescendantsInstances = { player.Character,  MunitionSystemConfig.ProjectileFolder, turretInfo.TurretModel } :: { Instance }

	local raycastBlacklist = TurretServerFacade.getPlayerRaycastBlacklist(player)
	if raycastBlacklist then
		for _, instance: Instance in ipairs(raycastBlacklist) do
			table.insert(filterDescendantsInstances, instance)
		end
	end

	raycastParams.FilterDescendantsInstances = filterDescendantsInstances
	return raycastParams
end

return module
