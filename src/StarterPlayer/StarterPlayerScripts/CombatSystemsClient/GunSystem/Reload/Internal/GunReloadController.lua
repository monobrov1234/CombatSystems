--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local GunSystem = script.Parent.Parent.Parent
local BackpackEvents = require(GunSystem.Platform.Events.BackpackEvents)
local GunClientFacade = require(GunSystem.Platform.GunClientFacade)
local GunFacade = require(CombatSystemsShared.GunSystem.GunFacade)
local GunSystemConfig = require(CombatSystemsShared.GunSystem.GunSystemConfig)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local SoundUtil = require(CombatSystemsShared.Utils.SoundUtil)

-- IMPORTS INTERNAL
local GunReloadEvents = require(script.Parent.Parent.Events.GunReloadEvents)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player
local reloadRemote = CombatSystemsShared.GunSystem.Events.Core.ClientToServer.ReloadGun
local replicateReloadRemote = CombatSystemsShared.GunSystem.Events.Core.ReplicateReloadGun

-- FINALS
local log: Logger.SelfObject = Logger.new("GunReloadController")

-- STATE
local reloadTask: thread?
local gunInfo: GunFacade.GunInfo?
local reloading = false

-- PUBLIC API
function module.init()
	-- SUBSCRIPTIONS
	UserInputService.InputBegan:Connect(funcs.handleInputBegan)
	BackpackEvents.GunEquipped:connect(funcs.handleGunEquipped)
	BackpackEvents.GunUnequipped:connect(funcs.handleGunUnequipped)
	replicateReloadRemote.OnClientEvent:Connect(funcs.handleReplicateReload)
end

function module.tryReloadGun()
	if not gunInfo then return end
	if reloading then return end
	if not player.Character or not player.Character:FindFirstChild("Left Arm") then return end

	local state: GunClientFacade.GunState? = GunClientFacade.getStateFor(gunInfo.Tool)
	assert(state)
	if state.SharedState.MagSize >= gunInfo.Config.MagSize then return end
	if state.SharedState.AmmoSize <= 0 then return end
	if state.Dirty then return end
	reloading = true

	local reloadAnim = GunClientFacade.resolveAnim(gunInfo.Tool, gunInfo.Config.DecorConfig.AnimationsFolder:FindFirstChild("Reload"))
	assert(reloadAnim, "No reload anim for gun " .. gunInfo.Tool.Name)
	reloadAnim:Play()

	reloadTask = task.delay(gunInfo.Config.ReloadDuration, function()
		reloadTask = nil
		reloadRemote:FireServer((gunInfo :: GunFacade.GunInfo).Tool)
		reloadAnim:Stop()
		reloading = false
		state.Dirty = true
		log:debug("Reload finished")
	end)

	SoundUtil.play("Reload", gunInfo.AnimPart)
	replicateReloadRemote:FireServer()

	GunReloadEvents.ReloadStarted:fire(gunInfo.Config.ReloadDuration)
	log:debug("Reloading gun...")
end

function module.isReloading(): boolean
	return reloading
end

-- INTERNAL FUNCTIONS
function funcs.handleGunEquipped(newGunInfo: GunFacade.GunInfo)
	gunInfo = newGunInfo
end

function funcs.handleGunUnequipped()
	if reloadTask then task.cancel(reloadTask) end
	reloadTask = nil
	reloading = false
	gunInfo = nil
end

function funcs.handleInputBegan(input: InputObject, gameProcessed: boolean)
	if gameProcessed then return end
	if not gunInfo then return end

	local equipped = GunClientFacade.getEquippedGun()
	if not equipped or equipped.Tool ~= gunInfo.Tool then return end

	if input.KeyCode == GunSystemConfig.KeyBindings.ReloadKey then
		module.tryReloadGun()
	end
end

function funcs.handleReplicateReload(part: BasePart)
	SoundUtil.play("Reload", part)
end

return module
