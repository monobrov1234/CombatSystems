--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ApplicationService = require(ReplicatedStorage.CombatSystemsShared.ApplicationService)
local Logger = require(ReplicatedStorage.CombatSystemsShared.Utils.LoggerUtil)
local MunitionServerFacade = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)

-- IMPORTS INTERNAL
local ServerFireEvents = require(script.Parent.Parent.Events.ServerFireEvents)

-- FINALS
local _log: Logger.SelfObject = Logger.new("RaycastFireHandlerServer")

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(ServerFireEvents.PreFire, funcs.handlePreFire)
end

-- INTERNAL FUNCTIONS
function funcs.handlePreFire(ray: MunitionServerFacade.RayInfo)
	if ray.MunitionConfig.EnableBallistics then return end

	local result: RaycastResult? = workspace:Raycast(ray.Origin.Position, ray.Body.InitDirection * ray.MunitionConfig.MaxDistance, ray.RaycastParams)
	if not result then return end

	MunitionServerFacade.processMunitionFire(ray)
	MunitionServerFacade.processMunitionHit(ray, {
		HitPos = result.Position,
		Hit = result.Instance :: BasePart?
	})
end

return module
