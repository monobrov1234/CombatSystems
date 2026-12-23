--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local GunFacade = require(CombatSystemsShared.GunSystem.GunFacade)
local GunStateEvents = require(ServerScriptService.CombatSystemsServer.GunSystem.Platform.Events.GunStateEvents)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)

-- FINALS
local log: Logger.SelfObject = Logger.new("GunHandlingService")

-- PUBLIC API
function module.init()
	-- SUBSCRIPTIONS
	GunStateEvents.GunEquipped:connect(funcs.handleGunEquipped)
	GunStateEvents.GunUnequipped:connect(funcs.handleGunUnequipped)
end

-- INTERNAL FUNCTIONS
function funcs.handleGunEquipped(player: Player, gunInfo: GunFacade.GunInfo)
	local character = player.Character
	if not character then return end
	local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	local animator: Animator? = humanoid:FindFirstChildOfClass("Animator")
	if not animator then return end
	local torso = (humanoid.RigType == Enum.HumanoidRigType.R6
		and character:FindFirstChild("Torso")
		or character:FindFirstChild("UpperTorso")) :: BasePart?
	if not torso then return end

	local animPart = gunInfo.Tool:FindFirstChild("AnimPart") :: BasePart
	local toolAnim = Instance.new("Motor6D")
	toolAnim.Name = "toolAnim"
	toolAnim.Part0 = torso
	toolAnim.Part1 = animPart
	toolAnim.Parent = torso

	log:debug("Server gun equipped: {}", gunInfo.Tool.Name)
end

function funcs.handleGunUnequipped(player: Player, gunInfo: GunFacade.GunInfo)
	local character = player.Character
	if not character then return end
	local humanoid = character:FindFirstChild("Humanoid") :: Humanoid?
	if not humanoid then return end
	local torso = humanoid.RigType == Enum.HumanoidRigType.R6 and character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")
	if not torso then return end

	local toolAnim = torso:FindFirstChild("toolAnim")
	if not toolAnim then return end
	toolAnim:Destroy()

	log:debug("Server gun unequipped: {}", gunInfo.Tool.Name)
end

return module
