--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local GunFacade = require(CombatSystemsShared.GunSystem.GunFacade)
local GunStateEvents = require(ServerScriptService.CombatSystemsServer.GunSystem.Platform.Events.GunStateEvents)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)

-- FINALS
local log: Logger.SelfObject = Logger.new("GunHandlingService")

-- STATE
local lifetime: ApplicationService.Scope
local equipped: { [Tool]: ApplicationService.Scope } = {}

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	lifetime = scope

	-- SUBSCRIPTIONS
	scope.listen(GunStateEvents.GunEquipped, funcs.handleGunEquipped)
	scope.listen(GunStateEvents.GunUnequipped, funcs.handleGunUnequipped)
end

-- INTERNAL FUNCTIONS
function funcs.handleGunEquipped(player: Player, gunInfo: GunFacade.GunInfo)
	local character = player.Character
	if not character then return end
	local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	local animator: Animator? = humanoid:FindFirstChildOfClass("Animator")
	if not animator then return end
	if equipped[gunInfo.Tool] then return end
	local motor = GunFacade.attachToolMotor(humanoid, gunInfo.AnimPart)
	if not motor then return end

	local session = lifetime.own(motor)
	equipped[gunInfo.Tool] = session
	session.add(function() equipped[gunInfo.Tool] = nil end)
	log:debug("Server gun equipped: {}", gunInfo.Tool.Name)
end

function funcs.handleGunUnequipped(player: Player, gunInfo: GunFacade.GunInfo)
	local session = equipped[gunInfo.Tool]
	if not session then return end
	session.destroy()
	log:debug("Server gun unequipped: {}", gunInfo.Tool.Name)
end

return module
