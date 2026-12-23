--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local GunSystem = script.Parent.Parent.Parent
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
local toolAnim: Motor6D?

-- PUBLIC API
function module.init()
	-- SUBSCRIPTIONS
	BackpackEvents.GunEquipped:connect(funcs.handleGunEquipped, Signal.Priority.HIGH)
	BackpackEvents.GunUnequipped:connect(funcs.handleGunUnequipped, Signal.Priority.HIGH)
end

-- INTERNAL FUNCTIONS
function funcs.handleGunEquipped(gunInfo: GunFacade.GunInfo)
	local character: Model? = player.Character
	if not character then return end
	local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	local torso = (humanoid.RigType == Enum.HumanoidRigType.R6
		and character:FindFirstChild("Torso")
		or character:FindFirstChild("UpperTorso")) :: BasePart?
	if torso then
		toolAnim = Instance.new("Motor6D")
		assert(toolAnim)
		toolAnim.Name = "toolAnim"
		toolAnim.Part0 = torso
		toolAnim.Part1 = gunInfo.AnimPart
		toolAnim.Parent = torso

		toolAnim.C0 = CFrame.new(0, 500, 0)

		-- SUBSCRIPTIONS
		RunService.Heartbeat:Once(function()
			(toolAnim :: Motor6D).C0 = CFrame.new(0, 0, 0)
		end)
	else
		log:warn("Character torso not found!")
	end
end

function funcs.handleGunUnequipped(gunInfo: GunFacade.GunInfo)
	local loadedAnims = GunClientFacade.getLoadedAnimsFor(gunInfo.Tool)
	assert(loadedAnims)
	for _: Animation, track: AnimationTrack in pairs(loadedAnims) do
		if track.IsPlaying then
			track:Stop()
		end
	end

	if toolAnim then toolAnim:Destroy() end
end

return module
