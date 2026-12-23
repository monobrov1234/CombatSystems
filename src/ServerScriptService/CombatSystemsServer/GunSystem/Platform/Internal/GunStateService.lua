--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local GunFacade = require(CombatSystemsShared.GunSystem.GunFacade)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)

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
function module.start()
	for _, player in ipairs(Players:GetPlayers()) do
		funcs.hookPlayer(player)
	end

	-- SUBSCRIPTIONS
	Players.PlayerAdded:Connect(funcs.hookPlayer)
end

function module.getGunState(gunTool: Tool): GunState?
	return stateTable[gunTool]
end

-- INTERNAL FUNCTIONS
function funcs.handleGunAdded(player: Player, gunTool: Tool)
	if not gunTool:IsA("Tool") or not GunFacade.validateGun(gunTool) then return end
	if stateTable[gunTool] then return end

	local gunInfo = GunFacade.parseGunInfo(gunTool)

	local equippedTool: Tool?

	-- SUBSCRIPTIONS
	gunTool.AncestryChanged:Connect(function(child: Instance, newParent: Instance?)
		if child ~= gunTool then return end
		if newParent == player.Character then
			equippedTool = gunTool
			GunStateEvents.GunEquipped:fire(player, gunInfo)
		else
			if equippedTool == gunTool then
				equippedTool = nil
				GunStateEvents.GunUnequipped:fire(player, gunInfo)
			end

			if newParent ~= player.Backpack then
				stateTable[gunTool] = nil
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

function funcs.hookPlayerBackpack(player: Player)
	for _, tool: Instance in ipairs(player.Backpack:GetChildren()) do
		if not tool:IsA("Tool") then continue end
		funcs.handleGunAdded(player, tool)
	end

	-- SUBSCRIPTIONS
	player.Backpack.ChildAdded:Connect(function(child: Instance)
		if not child:IsA("Tool") then return end
		funcs.handleGunAdded(player, child)
	end)

	log:debug("Player backpack hooked: ", player.Name)
end

function funcs.hookPlayer(player: Player)
	funcs.hookPlayerBackpack(player)

	-- SUBSCRIPTIONS
	player.CharacterAdded:Connect(function()
		funcs.hookPlayerBackpack(player)
	end)

	log:debug("Player hooked: ", player.Name)
end

return module
