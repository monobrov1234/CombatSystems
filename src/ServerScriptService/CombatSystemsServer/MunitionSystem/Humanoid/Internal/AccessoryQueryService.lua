--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ApplicationService = require(ReplicatedStorage.CombatSystemsShared.ApplicationService)
local PlayerFacade = require(ServerScriptService.CombatSystemsServer.Platform.PlayerFacade)

-- PUBLIC API
function module.start(scope: ApplicationService.Scope)
	PlayerFacade.observePlayers(scope, function(player, playerScope)
		-- SUBSCRIPTIONS
		playerScope.listen(player.CharacterAppearanceLoaded, funcs.handleAppearanceLoaded)
		if player.Character and player:HasAppearanceLoaded() then
			funcs.handleAppearanceLoaded(player.Character)
		end
	end)
end

-- INTERNAL FUNCTIONS
function funcs.handleAppearanceLoaded(character: Model)
	for _, child in ipairs(character:GetChildren()) do
		if not child:IsA("Accessory") then continue end
		local handle = child:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then handle.CanQuery = false end
	end
end

return module
