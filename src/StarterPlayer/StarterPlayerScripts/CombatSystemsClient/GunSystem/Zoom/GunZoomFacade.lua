--!strict

local module = {}

-- IMPORTS INTERNAL
local GunZoomService = require(script.Parent.Internal.GunZoomService)

-- PUBLIC API
module.isZoomed = GunZoomService.isZoomed

return module
