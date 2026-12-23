--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local TurretFacade = require(CombatSystemsShared.TurretSystem.TurretFacade)

-- ROBLOX OBJECTS
local setTurretStateRemote = CombatSystemsShared.TurretSystem.Events.Core.ServerToClient.SetState

-- TYPES
export type PlayerTurretInfo = {
	turretInfo: TurretFacade.TurretInfo,
	raycastBlacklist: { Instance }?,
}

-- FINALS
local log: Logger.SelfObject = Logger.new("TurretStateService")

-- STATE
local turretStateTable = {} :: { [Model]: TurretFacade.TurretStateInfo }
local playerTurrets = {} :: { [Player]: PlayerTurretInfo? }

-- PUBLIC API
function module.init()
	-- SUBSCRIPTIONS
	Players.PlayerRemoving:Connect(function(player: Player)
		playerTurrets[player] = nil
	end)
end

function module.setPlayerTurretView(player: Player, turretInfo: TurretFacade.TurretInfo?, raycastBlacklist: { Instance }?)
	if not turretInfo then
		playerTurrets[player] = nil
		log:debug("Player {} server turret info cleared", player.Name)
		return
	end

	local stateInfo: TurretFacade.TurretStateInfo = module.getTurretState(turretInfo) or funcs.setupStateFor(turretInfo)
	stateInfo.UsingMainGun = true -- by default erase coax state

	playerTurrets[player] = {
		turretInfo = turretInfo,
		raycastBlacklist = raycastBlacklist,
	} :: PlayerTurretInfo

	setTurretStateRemote:FireClient(player, stateInfo)

	log:debug("Player {} server turret info set to {}", player.Name, turretInfo.TurretModel.Name)
end

function module.getPlayerCurrentTurret(player: Player): TurretFacade.TurretInfo?
	local playerTurretInfo = playerTurrets[player]
	return playerTurretInfo and playerTurretInfo.turretInfo
end

function module.getPlayerRaycastBlacklist(player: Player): { Instance }?
	local playerTurretInfo = playerTurrets[player]
	return playerTurretInfo and playerTurretInfo.raycastBlacklist
end

function module.getTurretState(turretInfo: TurretFacade.TurretInfo): TurretFacade.TurretStateInfo?
	return turretStateTable[turretInfo.TurretModel]
end

-- INTERNAL FUNCTIONS
function funcs.setupStateFor(turretInfo: TurretFacade.TurretInfo): TurretFacade.TurretStateInfo
	local turretModel: Model = turretInfo.TurretModel
	assert(turretStateTable[turretModel] == nil)

	local gunConfig = turretInfo.TurretConfig.GunConfig
	local clipSizeStorage = {} :: { [string]: number }
	local munitionStorage = {} :: { [string]: number }
	for _, data in ipairs(gunConfig.AmmoTypes) do
		clipSizeStorage[data.name] = gunConfig.ClipSize
		munitionStorage[data.name] = data.stored
	end

	local entry: TurretFacade.TurretStateInfo = {
		SelectedMunition = gunConfig.AmmoTypes[1].name,
		ClipSizeStorage = clipSizeStorage,
		MunitionStorage = munitionStorage,
		UsingMainGun = false,
		CoaxClipSize = gunConfig.CoaxConfig.ClipSize,
		CoaxAmmoSize = gunConfig.CoaxConfig.AmmoSize,
	}
	turretStateTable[turretModel] = entry

	-- SUBSCRIPTIONS
	turretModel.Destroying:Once(function()
		log:debug("Turret {} destroyed, removing its state", turretModel.Name)
		turretStateTable[turretModel] = nil
	end)

	return entry
end

return module
