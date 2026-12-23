--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CombatSystemsClient = script.Parent.Parent.Parent.Parent
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local TurretSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local ConnectionCleaner = require(CombatSystemsShared.Utils.ConnectionCleaner)
local MunitionClientFacade = require(CombatSystemsClient.MunitionSystem.Platform.MunitionClientFacade)
local RecoilUtil = require(CombatSystemsShared.Utils.CameraRecoilUtil)
local TurretClientFacade = require(TurretSystem.Platform.TurretClientFacade)
local TurretFacade = require(CombatSystemsShared.TurretSystem.TurretFacade)
local TurretReloadEvents = require(TurretSystem.Reload.Events.TurretReloadEvents)
local TurretReloadFacade = require(TurretSystem.Reload.TurretReloadFacade)
local TurretSoundFacade = require(TurretSystem.Audio.TurretSoundFacade)
local TurretViewEvents = require(TurretSystem.Platform.Events.TurretViewEvents)

-- IMPORTS INTERNAL
local TurretFireEvents = require(script.Parent.Parent.Events.TurretFireEvents)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player

-- FINALS
local cleaner = ConnectionCleaner.new()

-- STATE
local recoilUtil = RecoilUtil.new()
local turretInfo: TurretFacade.TurretInfo?
local turretState: TurretFacade.TurretStateInfo?
local isFiring = false
local autoFireConnection: RBXScriptConnection?
local lastShootTime = 0
local lastShootTimeCoax = 0

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(UserInputService.InputBegan, funcs.handleInputBegan)
	scope.listen(UserInputService.InputEnded, funcs.handleInputEnded)
	scope.listen(TurretViewEvents.TurretViewSet, funcs.handleTurretViewSet)
	scope.listen(TurretViewEvents.TurretStateChanged, funcs.handleTurretStateChanged)
	scope.listen(TurretViewEvents.TurretViewCleared, funcs.handleTurretViewCleared)
	scope.listen(TurretReloadEvents.GunSwitched, funcs.handleGunSwitch)
end

function module.start(scope: ApplicationService.Scope)
	recoilUtil:Start()
end

function module.destroy()
	recoilUtil:Destroy()
	cleaner:disconnectAll()
end

-- INTERNAL FUNCTIONS
function funcs.handleTurretViewSet(newTurretInfo: TurretFacade.TurretInfo, customRayFilters: { Instance }?)
	turretInfo = newTurretInfo
end

function funcs.handleTurretViewCleared()
	cleaner:disconnectAll()

	funcs.stopAutoFire()
	lastShootTime = 0
	lastShootTimeCoax = 0

	turretInfo = nil
	turretState = nil
end

function funcs.handleTurretStateChanged(newTurretState: TurretFacade.TurretStateInfo?)
	turretState = newTurretState
end

function funcs.handleInputBegan(input: InputObject, gameProcessed: boolean)
	if gameProcessed then return end
	if not turretInfo or not turretState then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		funcs.startAutoFire()
	end
end

function funcs.handleInputEnded(input: InputObject, gameProcessed: boolean)
	if gameProcessed then return end
	if not turretInfo or not turretState then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		funcs.stopAutoFire()
	end
end

function funcs.handleGunSwitch()
	funcs.stopAutoFire()
end

function funcs.startAutoFire()
	if isFiring then return end
	if (TurretClientFacade.getCurrentClipSize() or 0) <= 0 then return end
	isFiring = true
	autoFireConnection = cleaner:add(RunService.Heartbeat:Connect(funcs.fireTurret)) :: RBXScriptConnection
end

function funcs.stopAutoFire()
	if autoFireConnection then
		cleaner:disconnect(autoFireConnection)
		autoFireConnection = nil
	end
	isFiring = false
end

function funcs.fireTurret()
	local state = turretState
	if not turretInfo or not state then return end
	if not player.Character or (not player.Character:FindFirstChild("Right Arm") and not player.Character:FindFirstChild("Left Arm")) then return end
	if (TurretClientFacade.getCurrentClipSize() or 0) <= 0 then return end
	if state.UsingMainGun and TurretReloadFacade.isReloading() then return end
	if not state.UsingMainGun and TurretReloadFacade.isReloadingCoax() then return end

	local firerateRPM: number? = TurretClientFacade.getFirerateRPM()
	assert(firerateRPM)

	if firerateRPM <= 0 then return end
	if os.clock() - funcs.getLastShootTime() < 60 / firerateRPM then return end

	local firingPart: BasePart = (state.UsingMainGun and turretInfo.FiringPoint or turretInfo.FiringPointCoax) :: BasePart
	local spreadConfig = state.UsingMainGun and turretInfo.TurretConfig.GunConfig.SpreadConfig
		or turretInfo.TurretConfig.GunConfig.CoaxConfig.SpreadConfig
	local direction = (turretInfo.PitchMotor.Part1 :: BasePart).CFrame.LookVector

	local raycastParams: RaycastParams? = TurretClientFacade.getCurrentRaycastParams()
	assert(raycastParams)
	local selectedMunition: string? = TurretClientFacade.getCurrentSelectedMunition()
	assert(selectedMunition)
	MunitionClientFacade.fireMunition({
		MunitionName = selectedMunition,
		Origin = firingPart,
		DirectionVec = direction,
		RaycastParams = raycastParams,
		SpreadYawDeg = spreadConfig.Yaw,
		SpreadPitchDeg = spreadConfig.Pitch
	})

	local currentClipSize: number? = TurretClientFacade.getCurrentClipSize()
	assert(currentClipSize)
	TurretClientFacade.setClipSize(currentClipSize - 1)
	funcs.setLastShootTime(os.clock())

	local recoilConfig = state.UsingMainGun and turretInfo.TurretConfig.GunConfig.RecoilConfig
		or turretInfo.TurretConfig.GunConfig.CoaxConfig.RecoilConfig
	recoilUtil:Kick(recoilConfig.Pitch, recoilConfig.Yaw, nil, recoilConfig.Strength, recoilConfig.LerpTime)

	TurretSoundFacade.play(state.UsingMainGun and "Fire" or "FireCoax", firingPart)
	TurretFireEvents.TurretFired:fire()
end

function funcs.reset()
	cleaner:disconnectAll()
	isFiring = false
	lastShootTime = 0
	lastShootTimeCoax = 0
	if autoFireConnection then
		cleaner:disconnect(autoFireConnection)
		autoFireConnection = nil
	end
end

function funcs.getLastShootTime(): number
	assert(turretState)
	return turretState.UsingMainGun and lastShootTime or lastShootTimeCoax
end

function funcs.setLastShootTime(newTime: number)
	assert(turretState)
	if turretState.UsingMainGun then
		lastShootTime = newTime
	else
		lastShootTimeCoax = newTime
	end
end

return module
