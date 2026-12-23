--!strict

local module = {}

-- IMPORTS INTERNAL
local PlayerGroupService = require(script.Parent.Internal.PlayerGroupService)
local PlayerLifecycleService = require(script.Parent.Internal.PlayerLifecycleService)

-- PUBLIC API
module.observePlayers = PlayerLifecycleService.observePlayers
module.observeCharacters = PlayerLifecycleService.observeCharacters
module.getPlayerGroupIds = PlayerGroupService.getPlayerGroupIds
module.isInAnyWhitelistedGroup = PlayerGroupService.isInAnyWhitelistedGroup

return module
