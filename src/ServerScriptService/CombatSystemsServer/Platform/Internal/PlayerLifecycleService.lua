--!strict

local module = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ApplicationService = require(ReplicatedStorage.CombatSystemsShared.ApplicationService)

-- TYPES
type Scope = ApplicationService.Scope
type PlayerObserver = (Player, Scope) -> ()
type CharacterObserver = (Player, Model, Scope) -> ()

-- PUBLIC API
function module.observePlayers(scope: Scope, observe: PlayerObserver)
	local players: { [Player]: Scope } = {}

	local function addPlayer(player: Player)
		if players[player] then return end
		local playerScope = scope.child(player)
		players[player] = playerScope
		playerScope.add(function()
			players[player] = nil
		end)
		observe(player, playerScope)
	end

	-- SUBSCRIPTIONS
	scope.listen(Players.PlayerAdded, addPlayer)
	scope.listen(Players.PlayerRemoving, function(player: Player)
		local playerScope = players[player]
		if playerScope then playerScope.destroy() end
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		addPlayer(player)
	end
end

function module.observeCharacters(scope: Scope, observe: CharacterObserver)
	module.observePlayers(scope, function(player, playerScope)
		local current: Model?
		local characterScope: Scope?

		local function addCharacter(character: Model)
			if current == character then return end
			if characterScope then characterScope.destroy() end
			local lifetime = playerScope.child(character)
			current = character
			characterScope = lifetime
			lifetime.add(function()
				current = nil
				characterScope = nil
			end)
			observe(player, character, lifetime)
		end

		-- SUBSCRIPTIONS
		playerScope.listen(player.CharacterAdded, addCharacter)
		playerScope.listen(player.CharacterRemoving, function(character: Model)
			if current == character and characterScope then characterScope.destroy() end
		end)

		if player.Character then addCharacter(player.Character) end
	end)
end

return module
