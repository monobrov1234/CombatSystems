--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local GunSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local BackpackEvents = require(GunSystem.Platform.Events.BackpackEvents)
local GunClientFacade = require(GunSystem.Platform.GunClientFacade)
local GunFacade = require(CombatSystemsShared.GunSystem.GunFacade)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local Signal = require(CombatSystemsShared.Utils.Signal)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player

-- FINALS
local log: Logger.SelfObject = Logger.new("GunHandlingController")

-- STATE
local lifetime: ApplicationService.Scope
local equipped: ApplicationService.Scope?

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	lifetime = scope

	-- SUBSCRIPTIONS
	scope.listen(BackpackEvents.GunEquipped, funcs.handleGunEquipped, Signal.Priority.HIGH)
	scope.listen(BackpackEvents.GunUnequipped, funcs.handleGunUnequipped, Signal.Priority.HIGH)
end

-- INTERNAL FUNCTIONS
function funcs.handleGunEquipped(gunInfo: GunFacade.GunInfo)
	local character: Model? = player.Character
	if not character then return end
	local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	if equipped then equipped.destroy() end
	local motor = GunFacade.attachToolMotor(humanoid, gunInfo.AnimPart)
	if not motor then
		log:warn("Character torso not found!")
		return
	end

	local session = lifetime.own(motor)
	equipped = session
	session.add(function() equipped = nil end)
	motor.C0 = CFrame.new(0, 500, 0)

	-- SUBSCRIPTIONS
	session.add(RunService.Heartbeat:Once(function()
		motor.C0 = CFrame.new()
	end))
end

function funcs.handleGunUnequipped(gunInfo: GunFacade.GunInfo)
	local loadedAnims = GunClientFacade.getLoadedAnimsFor(gunInfo.Tool)
	assert(loadedAnims) -- should not happen
	for _: Animation, track: AnimationTrack in pairs(loadedAnims) do
		if track.IsPlaying then
			track:Stop()
		end
	end

	if equipped then equipped.destroy() end
end

return module
