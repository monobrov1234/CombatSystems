--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CombatSystemsClient = script.Parent.Parent.Parent.Parent
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local GunSystem = script.Parent.Parent.Parent
local CharacterFacade = require(CombatSystemsClient.Platform.CharacterFacade)
local BackpackEvents = require(GunSystem.Platform.Events.BackpackEvents)
local GunClientFacade = require(GunSystem.Platform.GunClientFacade)
local GunFacade = require(CombatSystemsShared.GunSystem.GunFacade)
local GunFireEvents = require(GunSystem.Fire.Events.GunFireEvents)
local GunFireFacade = require(GunSystem.Fire.GunFireFacade)
local GunReloadEvents = require(GunSystem.Reload.Events.GunReloadEvents)
local GunReloadFacade = require(GunSystem.Reload.GunReloadFacade)
local GunSystemConfig = require(CombatSystemsShared.GunSystem.GunSystemConfig)
local MovementEvents = require(CombatSystemsClient.MovementSystem.Events.MovementEvents)
local MovementFacade = require(CombatSystemsClient.MovementSystem.MovementFacade)

-- STATE
local humanoid: Humanoid
local gunInfo: GunFacade.GunInfo?
local idle = false
local sprintHold = false
local patrol = false

-- PUBLIC API
function module.init()
	-- SUBSCRIPTIONS
	CharacterFacade.onSpawn(funcs.handleCharacterAdded, function()
		RunService.Heartbeat:Connect(funcs.handleHumanoidMove)
		UserInputService.InputBegan:Connect(funcs.handleInputBegan)
		BackpackEvents.GunEquipped:connect(funcs.handleGunEquipped)
		BackpackEvents.GunUnequipped:connect(funcs.handleGunUnequipped)
		GunFireEvents.FireGun:connect(funcs.handleFireGun)
		GunReloadEvents.ReloadStarted:connect(funcs.handleReloadStarted)
		MovementEvents.SprintStateChanged:connect(funcs.handleSprintStateChange)
	end)
end

-- INTERNAL FUNCTIONS
function funcs.handleCharacterAdded(character: Model)
	humanoid = character:WaitForChild("Humanoid") :: Humanoid
end

function funcs.handleGunEquipped(newGunInfo: GunFacade.GunInfo)
	gunInfo = newGunInfo
	if MovementFacade.isSprinting() and humanoid.MoveDirection.Magnitude ~= 0 then
		funcs.setSprintHold(true)
	else
		funcs.setIdle(true)
	end
end

function funcs.handleGunUnequipped()
	idle = false
	sprintHold = false
	patrol = false
	gunInfo = nil
end

function funcs.handleInputBegan(input: InputObject, gameProcessed: boolean)
	if gameProcessed then return end
	if not gunInfo then return end

	if input.KeyCode == GunSystemConfig.KeyBindings.PatrolKey then
		if MovementFacade.isSprinting() and humanoid.MoveDirection.Magnitude ~= 0 then return end
		if GunFireFacade.isFiring() then return end
		if GunReloadFacade.isReloading() then return end

		if patrol then
			funcs.setPatrol(false)
		else
			funcs.setPatrol(true)
		end
	end
end

function funcs.handleSprintStateChange(oldState: boolean, newState: boolean)
	if not gunInfo then return end
	funcs.setPatrol(false)

	if not newState then
		funcs.setSprintHold(false)
		funcs.setIdle(true)
	end
end

function funcs.handleHumanoidMove()
	if not gunInfo then return end
	if not MovementFacade.isSprinting() then return end

	if GunReloadFacade.isReloading() then
		funcs.setSprintHold(false)
		funcs.setIdle(true)
		return
	end

	if sprintHold and humanoid.MoveDirection.Magnitude == 0 then
		funcs.setSprintHold(false)
		funcs.setIdle(true)
	elseif not sprintHold and humanoid.MoveDirection.Magnitude ~= 0 then
		funcs.setSprintHold(true)
		funcs.setPatrol(false)
		funcs.setIdle(false)
	end
end

function funcs.handleFireGun()
	funcs.setPatrol(false)
end

function funcs.handleReloadStarted(_duration: number)
	funcs.setPatrol(false)
end

function funcs.setIdle(value: boolean)
	if not gunInfo then return end
	if idle == value then return end

	local idleAnim: AnimationTrack? = GunClientFacade.resolveAnim(gunInfo.Tool, gunInfo.Config.DecorConfig.AnimationsFolder:FindFirstChild("Idle"))
	if not idleAnim then return end

	idle = value
	if value then idleAnim:Play()
	else idleAnim:Stop() end
end

function funcs.setSprintHold(value: boolean)
	if not gunInfo then return end
	if sprintHold == value then return end

	local sprintHoldAnim: AnimationTrack? = GunClientFacade.resolveAnim(gunInfo.Tool, gunInfo.Config.DecorConfig.AnimationsFolder:FindFirstChild("SprintHold"))
	if not sprintHoldAnim then return end

	sprintHold = value
	if value then sprintHoldAnim:Play()
	else sprintHoldAnim:Stop() end
end

function funcs.setPatrol(value: boolean)
	if not gunInfo then return end
	if patrol == value then return end

	local patrolAnim: AnimationTrack? = GunClientFacade.resolveAnim(gunInfo.Tool, gunInfo.Config.DecorConfig.AnimationsFolder:FindFirstChild("Patrol"))
	if not patrolAnim then return end
	patrolAnim.Priority = Enum.AnimationPriority.Action2

	patrol = value
	if value then patrolAnim:Play()
	else patrolAnim:Stop() end
end

return module
