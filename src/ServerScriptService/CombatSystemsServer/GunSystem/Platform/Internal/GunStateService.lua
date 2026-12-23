--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local GunFacade = require(CombatSystemsShared.GunSystem.GunFacade)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local PlayerFacade = require(ServerScriptService.CombatSystemsServer.Platform.PlayerFacade)

-- IMPORTS INTERNAL
local GunStateEvents = require(script.Parent.Parent.Events.GunStateEvents)

-- TYPES
export type SharedGunState = GunFacade.SharedGunState
export type GunState = {
	SharedState: SharedGunState,
	LastShootTime: number,
}

-- FINALS
local log: Logger.SelfObject = Logger.new("GunStateService")

-- STATE
local stateTable: { [Tool]: GunState } = {}

-- PUBLIC API
function module.start(scope: ApplicationService.Scope)
	PlayerFacade.observePlayers(scope, funcs.hookPlayer)
end

function module.destroy()
	table.clear(stateTable)
end

function module.getGunState(gunTool: Tool): GunState?
	return stateTable[gunTool]
end

-- INTERNAL FUNCTIONS
function funcs.handleGunAdded(player: Player, gunTool: Tool, playerScope: ApplicationService.Scope)
	if not gunTool:IsA("Tool") or not GunFacade.validateGun(gunTool) then return end
	if stateTable[gunTool] then return end

	local gunInfo = GunFacade.parseGunInfo(gunTool)

	local equippedTool: Tool?
	local toolScope = playerScope.child(gunTool)
	toolScope.add(function()
		stateTable[gunTool] = nil
		if equippedTool then GunStateEvents.GunUnequipped:fire(player, gunInfo) end
	end)

	-- SUBSCRIPTIONS
	toolScope.listen(gunTool.AncestryChanged, function(child: Instance, newParent: Instance?)
		if child ~= gunTool then return end
		if newParent and newParent == player.Character then
			equippedTool = gunTool
			GunStateEvents.GunEquipped:fire(player, gunInfo)
		else
			if equippedTool == gunTool then
				equippedTool = nil
				GunStateEvents.GunUnequipped:fire(player, gunInfo)
			end

			if not newParent or newParent ~= player:FindFirstChildOfClass("Backpack") then
				toolScope.destroy()
				log:debug("Server gun removed: {}", gunTool.Name)
			end
		end
	end)

	stateTable[gunTool] = {
		SharedState = {
			MagSize = gunInfo.Config.MagSize,
			AmmoSize = gunInfo.Config.AmmoSize,
		},
		LastShootTime = 0,
	}

	log:debug("Server gun added: {}", gunTool.Name)
end

function funcs.hookPlayer(player: Player, playerScope: ApplicationService.Scope)
	local current: Backpack?
	local backpackScope: ApplicationService.Scope?

	local function addTool(child: Instance)
		if child:IsA("Tool") then funcs.handleGunAdded(player, child, playerScope) end
	end

	local function hookBackpack(child: Instance)
		if not child:IsA("Backpack") or child == current then return end
		if backpackScope then backpackScope.destroy() end
		local lifetime = playerScope.child(child)
		backpackScope = lifetime
		current = child
		lifetime.add(function()
			backpackScope = nil
			current = nil
		end)
		lifetime.listen(child.ChildAdded, addTool)
		for _, tool in ipairs(child:GetChildren()) do addTool(tool) end
	end

	-- SUBSCRIPTIONS
	playerScope.listen(player.ChildAdded, hookBackpack)
	playerScope.listen(player.ChildRemoved, function(child)
		if child == current and backpackScope then backpackScope.destroy() end
	end)

	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then hookBackpack(backpack) end
end

return module
