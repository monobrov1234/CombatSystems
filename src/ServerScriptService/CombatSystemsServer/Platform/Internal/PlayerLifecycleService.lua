--!strict

local module = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ConnectionCleaner = require(ReplicatedStorage.CombatSystemsShared.Utils.ConnectionCleaner)

-- TYPES
type Cleaner = ConnectionCleaner.SelfObject
type Cleanup = () -> ()
type PlayerObserver = (Player, Cleaner) -> Cleanup?
type CharacterObserver = (Player, Model, Cleaner) -> Cleanup?

-- PUBLIC API
function module.observePlayers(observe: PlayerObserver)
	local players: { [Player]: Cleanup } = {}

	local function removePlayer(player: Player)
		local remove = players[player]
		if not remove then return end
		players[player] = nil
		remove()
	end

	local function addPlayer(player: Player)
		if players[player] then return end
		local playerCleaner = ConnectionCleaner.new()
		local cleanup: Cleanup?
		local function releasePlayer()
			playerCleaner:destroy()
			if cleanup then cleanup() end
		end
		players[player] = releasePlayer
		playerCleaner:add(player.Destroying:Connect(function() removePlayer(player) end))
		cleanup = observe(player, playerCleaner)
		if players[player] ~= releasePlayer and cleanup then cleanup() end
	end

	-- SUBSCRIPTIONS
	Players.PlayerAdded:Connect(addPlayer)
	Players.PlayerRemoving:Connect(removePlayer)
	for _, player in Players:GetPlayers() do addPlayer(player) end
end

function module.observeCharacters(observe: CharacterObserver)
	module.observePlayers(function(player, playerCleaner)
		local current: Model?
		local currentCleaner: Cleaner?
		local cleanup: Cleanup?

		local function removeCharacter()
			current = nil
			if currentCleaner then currentCleaner:destroy() end
			currentCleaner = nil
			local remove = cleanup
			cleanup = nil
			if remove then remove() end
		end

		local function addCharacter(character: Model)
			if current == character then return end
			removeCharacter()
			local characterCleaner = ConnectionCleaner.new()
			current = character
			currentCleaner = characterCleaner
			characterCleaner:add(character.Destroying:Connect(removeCharacter))
			local remove = observe(player, character, characterCleaner)
			if currentCleaner == characterCleaner then
				cleanup = remove
			elseif remove then
				remove()
			end
		end

		-- SUBSCRIPTIONS
		playerCleaner:add(player.CharacterAdded:Connect(addCharacter))
		playerCleaner:add(player.CharacterRemoving:Connect(function(character: Model)
			if current == character then removeCharacter() end
		end))
		if player.Character then addCharacter(player.Character) end
		return removeCharacter
	end)
end

return module
