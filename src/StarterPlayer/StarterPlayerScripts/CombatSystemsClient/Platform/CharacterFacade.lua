--!strict

local module = {}

-- IMPORTS INTERNAL
local CharacterService = require(script.Parent.Internal.CharacterService)

-- PUBLIC API
module.onSpawn = CharacterService.onSpawn
module.observe = CharacterService.observe
module.unobserve = CharacterService.unobserve

return module
