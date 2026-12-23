--!strict

local module = {}

-- IMPORTS
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ApplicationService = require(ReplicatedStorage.CombatSystemsShared.ApplicationService)
local Logger = require(ReplicatedStorage.CombatSystemsShared.Utils.LoggerUtil)

-- IMPORTS INTERNAL
local PlayerLifecycleService = require(script.Parent.PlayerLifecycleService)

-- FINALS
local log: Logger.SelfObject = Logger.new("PlayerGroupService")

-- STATE
local groupCache: { [number]: { number } } = {}

-- PUBLIC API
function module.start(scope: ApplicationService.Scope)
	PlayerLifecycleService.observePlayers(scope, function(player, playerScope)
		playerScope.add(function()
			groupCache[player.UserId] = nil
		end)
		playerScope.spawn(function()
			local groups = module.getPlayerGroupIds(player)
			log:info("Cached player {} groups, size {}", player.Name, #groups)
		end)
	end)
end

function module.destroy()
	table.clear(groupCache)
end

function module.getPlayerGroupIds(player: Player): { number }
	if not player:IsDescendantOf(Players) then
		return {}
	end

	local groups: { number }? = groupCache[player.UserId]
	if not groups then
		local success, result: { { Id: number } } = pcall(function()
			return GroupService:GetGroupsAsync(player.UserId)
		end)
		if not success then
			warn("failed to get player groups")
			return {}
		end

		local groupIds: { number } = {}
		for _, groupInfo in ipairs(result) do
			table.insert(groupIds, groupInfo.Id)
		end

		groupCache[player.UserId] = groupIds
		return groupIds
	else
		return groups
	end
end

function module.isInAnyWhitelistedGroup(player: Player, groupWhitelist: { number }): boolean
	local groupIds: { number } = module.getPlayerGroupIds(player)
	for _, id: number in ipairs(groupIds) do
		if table.find(groupWhitelist, id) then return true end
	end
	return false
end

return module
