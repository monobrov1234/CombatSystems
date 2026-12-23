--!strict

local module = {}

-- IMPORTS INTERNAL
local CharacterService = require(script.Parent.Internal.CharacterService)

-- PUBLIC API
module.observe = CharacterService.observe

return module
