--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ApplicationService = require(ReplicatedStorage.CombatSystemsShared.ApplicationService)

-- STATE
module.calls = {} :: { string }
module.fail = false

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	table.insert(module.calls, "init")
	scope.add(function() table.insert(module.calls, "cleanup") end)
end

function module.start()
	table.insert(module.calls, "start")
	if module.fail then error("Fixture failed") end
end

function module.destroy()
	table.insert(module.calls, "destroy")
end

return module
