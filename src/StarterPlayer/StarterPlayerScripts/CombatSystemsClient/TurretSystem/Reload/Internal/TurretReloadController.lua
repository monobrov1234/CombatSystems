--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local TurretSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local ConnectionCleaner = require(CombatSystemsShared.Utils.ConnectionCleaner)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local TurretClientFacade = require(TurretSystem.Platform.TurretClientFacade)
local TurretFacade = require(CombatSystemsShared.TurretSystem.TurretFacade)
local TurretSoundFacade = require(TurretSystem.Audio.TurretSoundFacade)
local TurretSystemConfig = require(CombatSystemsShared.TurretSystem.TurretSystemConfig)
local TurretViewEvents = require(TurretSystem.Platform.Events.TurretViewEvents)

-- IMPORTS INTERNAL
local TurretReloadEvents = require(script.Parent.Parent.Events.TurretReloadEvents)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player
local switchShellsRemote = CombatSystemsShared.TurretSystem.Events.Core.ClientToServer.SwitchShells
local switchGunRemote = CombatSystemsShared.TurretSystem.Events.Core.ClientToServer.SwitchGun
local reloadRemote = CombatSystemsShared.TurretSystem.Events.Core.ClientToServer.ReloadTurret
local replicateReloadSoundRemote = CombatSystemsShared.TurretSystem.Events.Core.ReplicateReloadSound

-- FINALS
local log: Logger.SelfObject = Logger.new("TurretReloadController")
local cleaner = ConnectionCleaner.new()

-- STATE
local turretInfo: TurretFacade.TurretInfo?
local turretState: TurretFacade.TurretStateInfo?
local reloading = false
local reloadingCoax = false
local reloadEndTime = 0

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(UserInputService.InputBegan, funcs.handleInputBegan)
	scope.listen(TurretViewEvents.TurretViewSet, funcs.handleTurretViewSet)
	scope.listen(TurretViewEvents.TurretViewCleared, funcs.handleTurretViewCleared)
	scope.listen(TurretViewEvents.TurretStateChanged, funcs.handleTurretStateChanged)
	scope.listen(reloadRemote.OnClientEvent, funcs.handleReloadFinished)
end

function module.destroy()
	cleaner:disconnectAll()
end

function module.isReloading()
	return reloading
end

function module.isReloadingCoax()
	return reloadingCoax
end

function module.getReloadEndTime(): number
	return reloadEndTime
end

-- INTERNAL FUNCTIONS
function funcs.handleTurretViewSet(newTurretInfo: TurretFacade.TurretInfo)
	turretInfo = newTurretInfo
end

function funcs.handleTurretViewCleared()
	cleaner:disconnectAll()
	turretInfo = nil
	turretState = nil
	reloading = false
	reloadingCoax = false
	reloadEndTime = 0
end

function funcs.handleTurretStateChanged(newTurretState: TurretFacade.TurretStateInfo?)
	turretState = newTurretState
end

function funcs.handleInputBegan(input: InputObject, gameProcessed: boolean)
	local state = turretState
	if gameProcessed then return end
	if not turretInfo or not state then return end

	local bindings = TurretSystemConfig.KeyBindings
	if turretInfo.TurretConfig.GunConfig.EnableCoax then
		if input.KeyCode == bindings.MainGunKey and not state.UsingMainGun then
			funcs.switchGun(true)
			TurretReloadEvents.GunSwitched:fire(true)
			return
		elseif input.KeyCode == bindings.CoaxGunKey and state.UsingMainGun then
			funcs.switchGun(false)
			TurretReloadEvents.GunSwitched:fire(false)
			return
		end
	end

	if reloading or reloadingCoax then return end
	local clipSize: number? = TurretClientFacade.getCurrentClipSize()
	assert(clipSize)

	if input.KeyCode == bindings.ReloadKey or (input.UserInputType == Enum.UserInputType.MouseButton1 and clipSize == 0) then
		funcs.reloadTurret(state.UsingMainGun)
	elseif input.KeyCode == bindings.SwitchShellsKey and state.UsingMainGun then
		funcs.switchShells()
	end
end

function funcs.handleReloadFinished()
	reloading = false
	reloadingCoax = false
end

function funcs.reloadTurret(usingMain: boolean)
	if reloading or reloadingCoax then return end
	if not player.Character or (not player.Character:FindFirstChild("Right Arm") and not player.Character:FindFirstChild("Left Arm")) then return end

	assert(turretInfo and turretState)
	local currentClipSize: number? = TurretClientFacade.getCurrentClipSize()
	local currentStoredAmmo: number? = TurretClientFacade.getCurrentStoredAmmo()
	assert(currentClipSize and currentStoredAmmo)
	if currentClipSize == funcs.getMaxClipSize() then return end
	if currentStoredAmmo == 0 then return end

	if usingMain then
		reloading = true
	else
		reloadingCoax = true
	end

	local reloadDuration: number = funcs.getReloadDuration()
	TurretReloadEvents.ReloadStarted:fire(reloadDuration)
	log:debug("Client reload timer started")

	cleaner:add(task.delay(reloadDuration, function()
		reloadRemote:FireServer(usingMain)
		log:debug("Server reload finished event called")
	end))
	reloadEndTime = os.clock() + reloadDuration

	TurretSoundFacade.play(turretState.UsingMainGun and "Reload" or "ReloadCoax", turretInfo.PitchMotor.Part1 :: BasePart)
	replicateReloadSoundRemote:FireServer(false, turretState.UsingMainGun)
end

function funcs.switchShells()
	if reloading then return end
	if not player.Character or (not player.Character:FindFirstChild("Right Arm") and not player.Character:FindFirstChild("Left Arm")) then return end

	assert(turretInfo and turretState)
	if not turretState.UsingMainGun then return end
	if #turretInfo.TurretConfig.GunConfig.AmmoTypes == 1 then return end
	reloading = true

	local reloadDuration: number = funcs.getReloadDuration()
	TurretReloadEvents.ReloadStarted:fire(reloadDuration)

	cleaner:add(task.delay(reloadDuration, function()
		switchShellsRemote:FireServer()
	end))
	reloadEndTime = os.clock() + reloadDuration

	TurretSoundFacade.play("Switch", turretInfo.PitchMotor.Part1 :: BasePart)
	replicateReloadSoundRemote:FireServer(true, turretState.UsingMainGun)
end

function funcs.switchGun(usingMainGun: boolean)
	assert(turretInfo)
	switchGunRemote:FireServer(usingMainGun)
	local soundParent = turretInfo.YawMotor.Part0 :: BasePart
	TurretSoundFacade.play("CoaxSelect", soundParent)
end

function funcs.getMaxClipSize(): number
	assert(turretInfo and turretState)
	local gunConfig = turretInfo.TurretConfig.GunConfig
	return turretState.UsingMainGun and gunConfig.ClipSize or gunConfig.CoaxConfig.ClipSize
end

function funcs.getReloadDuration(): number
	assert(turretInfo and turretState)
	local gunConfig = turretInfo.TurretConfig.GunConfig
	return turretState.UsingMainGun and gunConfig.ReloadDuration or gunConfig.CoaxConfig.ReloadDuration
end

return module
