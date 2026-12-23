--!strict

local module = {}

-- IMPORTS INTERNAL
local GunRigService = require(script.Parent.Internal.GunRigService)

-- PUBLIC API
module.rigGuns = GunRigService.rigGuns
module.rigGun = GunRigService.rigGun

return module
