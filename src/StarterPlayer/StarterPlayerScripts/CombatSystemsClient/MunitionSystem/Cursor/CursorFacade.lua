--!strict

local module = {}

-- IMPORTS INTERNAL
local CursorController = require(script.Parent.Internal.CursorController)

-- PUBLIC API
module.enableCursor = CursorController.enableCursor
module.disableCursor = CursorController.disableCursor
module.setCursor = CursorController.setCursor

return module
