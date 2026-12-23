--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local DObjectHitEvents = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Destructible.Events.DObjectHitEvents)
local DestructibleObjectConfig = require(CombatSystemsShared.MunitionSystem.DestructibleObjectConfig)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)
local MunitionServerFacade = require(ServerScriptService.CombatSystemsServer.MunitionSystem.Platform.MunitionServerFacade)
local Signal = require(CombatSystemsShared.Utils.Signal)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)
local VehicleSystemConfig = require(CombatSystemsShared.VehicleSystem.VehicleSystemConfig)

-- ROBLOX OBJECTS
local assets = CombatSystemsShared.VehicleSystem.Assets.VehicleWreckDestroyHandler

-- FINALS
local _log: Logger.SelfObject = Logger.new("VehicleWreckDestroyHandler")
local RUST_COLOR = Color3.fromRGB(0, 0, 0)
local RUST_MATERIAL = Enum.Material.CorrodedMetal

-- STATE
local lifetime: ApplicationService.Scope

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	lifetime = scope

	-- SUBSCRIPTIONS
	scope.listen(DObjectHitEvents.ObjectHit, funcs.handleHit, Signal.Priority.NORMAL - 5)
end

-- INTERNAL FUNCTIONS
function funcs.handleHit(ray: MunitionServerFacade.RayInfo, rayHit: MunitionRayHitInfo.CommonFull, objectHit: DObjectHitEvents.ObjectHitInfo): boolean
	if objectHit.Damage == 0 then return false end
	if objectHit.Object:getHealth() > 0 then return false end

	local vehicle = objectHit.Object.object :: Instance
	if not vehicle:IsA("Model") then return false end
	if not VehicleFacade.validateVehicle(vehicle) then return false end

	local vehicleInfo = VehicleFacade.parseVehicleInfo(vehicle)

	vehicle:RemoveTag(VehicleSystemConfig.Tag)
	vehicle:RemoveTag(DestructibleObjectConfig.Tag)

	for _, part: Instance in ipairs(vehicle:GetDescendants() :: { Instance }) do
		if part:IsA("BasePart") then
			part.Color = RUST_COLOR
			part.Material = RUST_MATERIAL
		elseif part:IsA("ProximityPrompt") then
			part:Destroy()
		elseif part:IsA("CylindricalConstraint") then
			part.AngularActuatorType = Enum.ActuatorType.None
		end
	end

	lifetime.delay(10, function()
		vehicle:Destroy()
	end)

	local sound: Sound = assets.PipeSound:Clone()
	sound.Parent = vehicle.PrimaryPart
	sound:Play()

	local sound2: Sound = assets.ExplosionSound:Clone()
	sound2.Parent = vehicle.PrimaryPart
	sound2:Play()

	local engineFire = vehicleInfo.SystemParts:FindFirstChild("EngineFire") :: BasePart?
	if engineFire then
		local burning = engineFire:FindFirstChild("Burning") :: Sound
		burning:Play()

		local burningLight = engineFire:FindFirstChild("BurningLight") :: Light
		burningLight.Enabled = true

		for _, emitter: Instance in ipairs(engineFire:GetDescendants() :: { Instance }) do
			if emitter:IsA("ParticleEmitter") then emitter.Enabled = true end
		end
	end

	return true
end

return module
