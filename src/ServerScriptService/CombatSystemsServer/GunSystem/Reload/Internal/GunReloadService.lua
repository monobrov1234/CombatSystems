--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local GunFacade = require(CombatSystemsShared.GunSystem.GunFacade)
local GunServerFacade = require(ServerScriptService.CombatSystemsServer.GunSystem.Platform.GunServerFacade)

-- ROBLOX OBJECTS
local setStateRemote = CombatSystemsShared.GunSystem.Events.Core.ServerToClient.SetGunState
local reloadRemote = CombatSystemsShared.GunSystem.Events.Core.ClientToServer.ReloadGun
local replicateReloadRemote = CombatSystemsShared.GunSystem.Events.Core.ReplicateReloadGun

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(reloadRemote.OnServerEvent, funcs.handleGunReload)
	scope.listen(replicateReloadRemote.OnServerEvent, funcs.handleReplicateReload)
end

-- INTERNAL FUNCTIONS
function funcs.handleGunReload(player: Player, gunTool: Tool)
	local character = player.Character
	if not character then return end
	local equippedTool = character:FindFirstChildOfClass("Tool")
	if equippedTool ~= gunTool then return end

	local config = GunFacade.getConfig(gunTool.Name)
	assert(config)
	local state = GunServerFacade.getGunState(gunTool)
	assert(state)

	local ammoSize = state.SharedState.AmmoSize
	local magSize = state.SharedState.MagSize
	local neededAmmo = config.MagSize - magSize
	if ammoSize >= neededAmmo then
		state.SharedState.MagSize = config.MagSize
		state.SharedState.AmmoSize -= neededAmmo
	else
		state.SharedState.MagSize += ammoSize
		state.SharedState.AmmoSize = 0
	end

	setStateRemote:FireClient(player, gunTool, state.SharedState)
end

function funcs.handleReplicateReload(player: Player, gunTool: Tool)
	local character = player.Character
	if not character then return end
	local equippedTool = character:FindFirstChildOfClass("Tool")
	if equippedTool ~= gunTool then return end

	local gunInfo = GunFacade.parseGunInfo(gunTool)
	for _, pl: Player in ipairs(Players:GetPlayers()) do
		if pl == player then continue end
		replicateReloadRemote:FireClient(pl, gunInfo.AnimPart)
	end
end

return module
