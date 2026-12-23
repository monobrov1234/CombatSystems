--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local TurretServerFacade = require(ServerScriptService.CombatSystemsServer.TurretSystem.Platform.TurretServerFacade)

-- ROBLOX OBJECTS
local setTurretStateRemote = CombatSystemsShared.TurretSystem.Events.Core.ServerToClient.SetState
local switchShellsRemote = CombatSystemsShared.TurretSystem.Events.Core.ClientToServer.SwitchShells
local switchGunRemote = CombatSystemsShared.TurretSystem.Events.Core.ClientToServer.SwitchGun
local reloadRemote = CombatSystemsShared.TurretSystem.Events.Core.ClientToServer.ReloadTurret
local replicateReloadSoundRemote = CombatSystemsShared.TurretSystem.Events.Core.ReplicateReloadSound

-- FINALS
local log: Logger.SelfObject = Logger.new("TurretReloadService")

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(reloadRemote.OnServerEvent, funcs.handleReloadTurret)
	scope.listen(switchShellsRemote.OnServerEvent, funcs.handleSwitchShells)
	scope.listen(switchGunRemote.OnServerEvent, funcs.handleSwitchGun)
	scope.listen(replicateReloadSoundRemote.OnServerEvent, funcs.handleReplicateReloadSound)
end

-- INTERNAL FUNCTIONS
function funcs.handleReloadTurret(player: Player, isMain: boolean)
	local turretInfo = TurretServerFacade.getPlayerCurrentTurret(player)
	assert(turretInfo)
	local stateInfo = TurretServerFacade.getTurretState(turretInfo)
	assert(stateInfo)

	local function refill(stored: number, clipSize: number, maxClipSize: number)
		local supplied = maxClipSize - clipSize
		local remaining = stored - supplied
		if remaining >= 0 then
			return maxClipSize, remaining
		else
			return clipSize + stored, 0
		end
	end

	if isMain then
		local selectedMunition = stateInfo.SelectedMunition
		local newClipSize, newStored =
			refill(stateInfo.MunitionStorage[selectedMunition], stateInfo.ClipSizeStorage[selectedMunition], turretInfo.TurretConfig.GunConfig.ClipSize)
		stateInfo.ClipSizeStorage[selectedMunition] = newClipSize
		stateInfo.MunitionStorage[selectedMunition] = newStored
	else
		local newClipSize, newStored = refill(stateInfo.CoaxAmmoSize, stateInfo.CoaxClipSize, turretInfo.TurretConfig.GunConfig.CoaxConfig.ClipSize)
		stateInfo.CoaxClipSize = newClipSize
		stateInfo.CoaxAmmoSize = newStored
	end

	log:debug("Turret reloaded for player {}", player.Name)

	setTurretStateRemote:FireClient(player, stateInfo)
	reloadRemote:FireClient(player)
end

function funcs.handleReplicateReloadSound(player: Player, switch: boolean, usingMainGun: boolean)
	assert(typeof(switch) == "boolean" and typeof(usingMainGun) == "boolean")
	local turretInfo = TurretServerFacade.getPlayerCurrentTurret(player)
	assert(turretInfo)

	for _, pl: Player in ipairs(Players:GetPlayers()) do
		if pl == player then continue end
		replicateReloadSoundRemote:FireClient(pl, turretInfo.PitchMotor.Part1, switch, usingMainGun)
	end
end

function funcs.handleSwitchShells(player: Player)
	local turretInfo = TurretServerFacade.getPlayerCurrentTurret(player)
	assert(turretInfo)
	local stateInfo = TurretServerFacade.getTurretState(turretInfo)
	assert(stateInfo)
	assert(#turretInfo.TurretConfig.GunConfig.AmmoTypes > 1)

	local currIndex: number? = nil
	for i, data in ipairs(turretInfo.TurretConfig.GunConfig.AmmoTypes) do
		if data.name == stateInfo.SelectedMunition then currIndex = i end
	end
	assert(currIndex) -- should never happen
	currIndex = currIndex :: number

	currIndex += 1
	if currIndex > #turretInfo.TurretConfig.GunConfig.AmmoTypes then currIndex = 1 end

	stateInfo.SelectedMunition = turretInfo.TurretConfig.GunConfig.AmmoTypes[currIndex].name

	funcs.handleReloadTurret(player, true)
end

function funcs.handleSwitchGun(player: Player, usingMainGun: boolean)
	local turretInfo = TurretServerFacade.getPlayerCurrentTurret(player)
	assert(turretInfo)
	local stateInfo = TurretServerFacade.getTurretState(turretInfo)
	assert(stateInfo)
	stateInfo.UsingMainGun = usingMainGun
	setTurretStateRemote:FireClient(player, stateInfo)
end

return module
