--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)

-- ROBLOX OBJECTS
local replicateFireSoundRemote = CombatSystemsShared.TurretSystem.Events.Core.ServerToClient.ReplicateFireSound
local replicateReloadSoundRemote = CombatSystemsShared.TurretSystem.Events.Core.ReplicateReloadSound

-- FINALS
local log: Logger.SelfObject = Logger.new("TurretSoundController")

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(replicateFireSoundRemote.OnClientEvent, funcs.handleReplicateFire)
	scope.listen(replicateReloadSoundRemote.OnClientEvent, funcs.handleReplicateReload)
end

function module.play(soundName: string, soundParent: Instance)
	funcs.playSound(soundName, soundParent)
end

-- INTERNAL FUNCTIONS
function funcs.handleReplicateFire(part: BasePart, usingMainGun: boolean)
	log:debug("Handling fire sound replication from {}", part.Position)
	funcs.playSound(usingMainGun and "Fire" or "FireCoax", part)
end

function funcs.handleReplicateReload(part: BasePart, switch: boolean, usingMainGun: boolean)
	if switch then
		log:debug("Handling munition switch sound replication from {}", part.Position)
		funcs.playSound("Switch", part)
	else
		log:debug("Handling reload sound replication from {}", part.Position)
		funcs.playSound(usingMainGun and "Reload" or "ReloadCoax", part)
	end
end

function funcs.playSound(soundName: string, soundParent: Instance)
	local sound = soundParent:FindFirstChild(soundName) :: Sound?
	if sound then
		assert(sound:IsA("Sound"))
		sound:Play()
	end
end

return module
