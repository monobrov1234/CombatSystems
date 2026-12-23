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
local GunSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local CharacterFacade = require(CombatSystemsClient.Platform.CharacterFacade)
local BackpackEvents = require(GunSystem.Platform.Events.BackpackEvents)
local CameraRecoilUtil = require(CombatSystemsShared.Utils.CameraRecoilUtil)
local ConnectionCleaner = require(CombatSystemsShared.Utils.ConnectionCleaner)
local GunClientFacade = require(GunSystem.Platform.GunClientFacade)
local GunFacade = require(CombatSystemsShared.GunSystem.GunFacade)
local GunReloadFacade = require(GunSystem.Reload.GunReloadFacade)
local GunZoomFacade = require(GunSystem.Zoom.GunZoomFacade)
local MovementFacade = require(CombatSystemsClient.MovementSystem.MovementFacade)
local MunitionClientFacade = require(CombatSystemsClient.MunitionSystem.Platform.MunitionClientFacade)
local SoundUtil = require(CombatSystemsShared.Utils.SoundUtil)

-- IMPORTS INTERNAL
local GunFireEvents = require(script.Parent.Parent.Events.GunFireEvents)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player
local mouse = player:GetMouse()
local replicateFireRemote = CombatSystemsShared.GunSystem.Events.Core.ServerToClient.ReplicateFireGun

-- FINALS
local cleaner = ConnectionCleaner.new()

-- STATE
local character: Model
local humanoid: Humanoid
local gunInfo: GunFacade.GunInfo?
local recoilUtil: CameraRecoilUtil.SelfObject?
local isFiring = false
local autoFireConnection: RBXScriptConnection?

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	CharacterFacade.observe(scope, funcs.handleCharacterAdded)
end

function module.isFiring(): boolean
	return isFiring
end

-- INTERNAL FUNCTIONS
function funcs.handleCharacterAdded(newCharacter: Model, scope: ApplicationService.Scope)
	character = newCharacter
	humanoid = character:WaitForChild("Humanoid") :: Humanoid
	scope.add(funcs.handleGunUnequipped)

	-- SUBSCRIPTIONS
	scope.listen(UserInputService.InputBegan, funcs.handleInputBegan)
	scope.listen(UserInputService.InputEnded, funcs.handleInputEnded)
	scope.listen(replicateFireRemote.OnClientEvent, funcs.handleReplicateFire)
	scope.listen(BackpackEvents.GunEquipped, funcs.handleGunEquipped)
	scope.listen(BackpackEvents.GunUnequipped, funcs.handleGunUnequipped)
end

function funcs.handleGunEquipped(newGunInfo: GunFacade.GunInfo)
	gunInfo = newGunInfo
	recoilUtil = CameraRecoilUtil.new()
	assert(recoilUtil)
	recoilUtil:Start()
end

function funcs.handleGunUnequipped()
	cleaner:disconnectAll()
	funcs.stopAutoFire()
	if recoilUtil then
		recoilUtil:Destroy()
		recoilUtil = nil
	end
	gunInfo = nil
end

function funcs.handleInputBegan(input: InputObject, gameProcessed: boolean)
	if gameProcessed then return end
	if not gunInfo then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if not funcs.canShoot() then
			local state: GunClientFacade.GunState? = GunClientFacade.getStateFor(gunInfo.Tool)
			assert(state)

			if state.SharedState.MagSize <= 0 then
				GunReloadFacade.tryReloadGun()
			end

			return
		end

		funcs.startAutoFire()
	end
end

function funcs.handleInputEnded(input: InputObject, gameProcessed: boolean)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		funcs.stopAutoFire()
	end
end

function funcs.handleReplicateFire(part: BasePart)
	SoundUtil.play("Fire", part)
end

function funcs.startAutoFire()
	assert(gunInfo)
	if isFiring then return end
	isFiring = true
	autoFireConnection = cleaner:add(RunService.Heartbeat:Connect(function(deltaTime: number)
		MovementFacade.setSprinting(false)
		funcs.tryFireGun()
	end)) :: RBXScriptConnection
end

function funcs.stopAutoFire()
	if autoFireConnection then
		cleaner:disconnect(autoFireConnection)
		autoFireConnection = nil
	end
	isFiring = false
end

function funcs.tryFireGun()
	if not gunInfo then return end
	if not funcs.canShoot() then return end

	local state: GunClientFacade.GunState? = GunClientFacade.getStateFor(gunInfo.Tool)
	assert(state)
	local raycastParams: RaycastParams? = GunClientFacade.getRaycastParams()
	assert(raycastParams)

	local spreadConfig = gunInfo.Config.SpreadConfig
	local spreadMultiplier = 1
	if humanoid.FloorMaterial == Enum.Material.Air then -- in air
		spreadMultiplier = spreadConfig.InAirSpreadMultiplier
	elseif MovementFacade.isCrouching() then -- crouching
		spreadMultiplier = spreadConfig.CrouchingSpreadMultiplier
	elseif GunZoomFacade.isZoomed() then -- zoomed
		spreadMultiplier = spreadConfig.ZoomSpreadMultiplier
	end

	MunitionClientFacade.fireMunition({
		MunitionName = gunInfo.Config.AmmoType,
		Origin = gunInfo.FiringPoint,
		DirectionVec = mouse.Hit.Position - gunInfo.FiringPoint.CFrame.Position,
		RaycastParams = raycastParams,
		SpreadYawDeg = spreadConfig.Yaw * spreadMultiplier,
		SpreadPitchDeg = spreadConfig.Pitch * spreadMultiplier,
	})

	state.SharedState.MagSize = math.max(0, state.SharedState.MagSize - 1)
	state.LastShootTime = os.clock()
	GunFireEvents.FireGun:fire()

	local recoilConfig = gunInfo.Config.RecoilConfig
	assert(recoilUtil)
	recoilUtil:Kick(recoilConfig.Pitch, recoilConfig.Yaw, nil, recoilConfig.Strength, recoilConfig.LerpTime)

	local shootAnim = GunClientFacade.resolveAnim(gunInfo.Tool, gunInfo.Config.DecorConfig.AnimationsFolder:FindFirstChild("Recoil"))
	assert(shootAnim, "No shoot animation for gun " .. gunInfo.Tool.Name)
	shootAnim:Play()
	SoundUtil.play("Fire", gunInfo.FiringPoint)

	if not funcs.canShoot() and state.SharedState.MagSize <= 0 then
		GunReloadFacade.tryReloadGun()
	end

	if not gunInfo.Config.AutoFire then
		funcs.stopAutoFire()
	end
end

function funcs.canShoot(): boolean
	if not gunInfo then return false end
	if humanoid:GetState() == Enum.HumanoidStateType.Dead then return false end
	if not character:FindFirstChild("Right Arm") then return false end
	if GunReloadFacade.isReloading() then return false end

	local state: GunClientFacade.GunState? = GunClientFacade.getStateFor(gunInfo.Tool)
	assert(state)
	if state.SharedState.MagSize <= 0 then return false end

	local clock = os.clock()
	if clock - state.LastShootTime < 60 / gunInfo.Config.FirerateRPM then return false end

	return true
end

return module
