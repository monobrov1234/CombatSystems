--!strict

local module = {}

-- IMPORTS
local ServerScriptService = game:GetService("ServerScriptService")
local MunitionServerFacade = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)

-- IMPORTS INTERNAL
local ServerFireEvents = require(script.Parent.Parent.Events.ServerFireEvents)

-- PUBLIC API
function module.serverFireMunition(ray: MunitionServerFacade.RayInfo)
	ServerFireEvents.PreFire:fire(ray)
end

return module
