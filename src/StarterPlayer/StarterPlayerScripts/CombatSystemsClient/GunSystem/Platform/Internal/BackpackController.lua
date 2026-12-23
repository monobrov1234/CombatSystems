--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local CharacterFacade = require(script.Parent.Parent.Parent.Parent.Platform.CharacterFacade)
local GunFacade = require(CombatSystemsShared.GunSystem.GunFacade)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)

-- IMPORTS INTERNAL
local BackpackEvents = require(script.Parent.Parent.Events.BackpackEvents)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player
local setStateRemote = CombatSystemsShared.GunSystem.Events.Core.ServerToClient.SetGunState

-- TYPES
export type SharedGunState = GunFacade.SharedGunState
export type GunState = { -- global gun state object, containing fields that server won't update and server updatable SharedState field
	SharedState: SharedGunState,
	LastShootTime: number,
	Dirty: boolean, -- used to block reloads until server updates shared state
}

-- FINALS
local log: Logger.SelfObject = Logger.new("GunBackpackController")

-- STATE
local lifetime: ApplicationService.Scope
local animator: Animator
local stateTable: { [Tool]: GunState } = {}
local loadedAnims: { [Tool]: { [Animation]: AnimationTrack } } = {}
local equippedGun: GunFacade.GunInfo?

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	CharacterFacade.observe(scope, funcs.handleCharacterAdded)
end

function module.getStateFor(gunTool: Tool): GunState?
	return stateTable[gunTool]
end

function module.resolveAnim(gunTool: Tool, anim: Instance?): AnimationTrack?
	if not anim or not anim:IsA("Animation") then return nil end
	local anims = module.getLoadedAnimsFor(gunTool)
	if anims then
		return anims[anim]
	else return nil end
end

function module.getLoadedAnimsFor(gunTool: Tool): { [Animation]: AnimationTrack }?
	return loadedAnims[gunTool]
end

function module.getEquippedGun(): GunFacade.GunInfo?
	return equippedGun
end

-- INTERNAL FUNCTIONS
function funcs.handleCharacterAdded(character: Model, scope: ApplicationService.Scope)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	animator = humanoid:WaitForChild("Animator") :: Animator
	lifetime = scope

	-- SUBSCRIPTIONS
	scope.listen(setStateRemote.OnClientEvent, funcs.handleSetGunState)
	funcs.hookBackpack(player:WaitForChild("Backpack") :: Backpack)
end

function funcs.handleGunAdded(gunTool: Tool)
	if not gunTool:IsA("Tool") then return end
	if not GunFacade.validateGun(gunTool) then return end
	local state = stateTable[gunTool]
	if state then return end -- gun already registered

	local gunInfo: GunFacade.GunInfo = GunFacade.parseGunInfo(gunTool)
	local toolScope = lifetime.child(gunTool)
	toolScope.add(function()
		funcs.handleGunRemoved(gunInfo)
	end)

	-- SUBSCRIPTIONS
	toolScope.listen(gunTool.AncestryChanged, function(child: Instance, newParent: Instance?)
		if child ~= gunTool then return end
		if newParent and newParent == player.Character then
			BackpackEvents.GunEquipped:fire(gunInfo)
			equippedGun = gunInfo
		else
			if equippedGun and equippedGun.Tool == gunTool then
				BackpackEvents.GunUnequipped:fire(gunInfo)
				stateTable[gunTool].Dirty = false -- to prevent desync where dirty will be true forever
				equippedGun = nil
			end

			if not newParent or newParent ~= player:FindFirstChildOfClass("Backpack") then
				toolScope.destroy()
			end
		end
	end)

	loadedAnims[gunTool] = {}
	for _, anim in ipairs(gunInfo.Config.DecorConfig.AnimationsFolder:GetChildren()) do
		if not anim:IsA("Animation") then continue end
		local track = animator:LoadAnimation(anim)
		track.Priority = Enum.AnimationPriority.Action
		loadedAnims[gunTool][anim] = track
	end

	stateTable[gunTool] = {
		SharedState = {
			MagSize = gunInfo.Config.MagSize,
			AmmoSize = gunInfo.Config.AmmoSize,
		},
		LastShootTime = 0,
		Dirty = false,
	}

	log:debug("Client gun added to inventory: {}", gunTool.Name)
end

function funcs.handleGunRemoved(gunInfo: GunFacade.GunInfo)
	if equippedGun and equippedGun.Tool == gunInfo.Tool then
		BackpackEvents.GunUnequipped:fire(gunInfo)
		equippedGun = nil
	end
	for _, track in pairs(loadedAnims[gunInfo.Tool]) do
		track:Destroy()
	end
	loadedAnims[gunInfo.Tool] = nil
	stateTable[gunInfo.Tool] = nil
	log:debug("Client gun removed from inventory: {}", gunInfo.Tool.Name)
end

function funcs.handleSetGunState(gunTool: Tool, newState: SharedGunState)
	local state = stateTable[gunTool]
	if state then
		state.SharedState = newState
		state.Dirty = false
		BackpackEvents.SetGunState:fire(gunTool, newState)
	end
end

function funcs.hookBackpack(backpack: Backpack)
	for _, tool: Instance in ipairs(backpack:GetChildren()) do
		if not tool:IsA("Tool") then continue end
		funcs.handleGunAdded(tool)
	end

	lifetime.child(backpack).listen(backpack.ChildAdded, function(child: Instance)
		if not child:IsA("Tool") then return end
		funcs.handleGunAdded(child)
	end)
end

return module
