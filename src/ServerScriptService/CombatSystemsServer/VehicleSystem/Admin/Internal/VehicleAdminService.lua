--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)
local VehicleSpawnFacade = require(ServerScriptService.CombatSystemsServer.VehicleSystem.Spawn.VehicleSpawnFacade)
local VehicleSystemConfig = require(CombatSystemsShared.VehicleSystem.VehicleSystemConfig)

-- ROBLOX OBJECTS
local adminDeleteRemote = CombatSystemsShared.VehicleSystem.Events.AdminTools.ClientToServer.DeleteVehicle
local adminSpawnRemote = CombatSystemsShared.VehicleSystem.Events.AdminTools.ClientToServer.SpawnVehicle

-- FINALS
local log: Logger.SelfObject = Logger.new("VehicleAdminService")

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(adminSpawnRemote.OnServerEvent, funcs.handleAdminVehicleSpawn)
	scope.listen(adminDeleteRemote.OnServerEvent, funcs.handleAdminVehicleDelete)
end

-- INTERNAL FUNCTIONS
function funcs.handleAdminVehicleSpawn(player: Player, vehicleName: string, spawnCframe: CFrame)
	assert(typeof(vehicleName) == "string" and typeof(spawnCframe) == "CFrame")
	log:debug("Handling admin vehicle spawn event for player {}", player.Name)

	local character: Model? = player.Character
	assert(character)
	local currentTool = character:FindFirstChildOfClass("Tool")
	assert(currentTool and currentTool:HasTag(VehicleSystemConfig.VehicleSpawnerToolTag))

	local vehicle = VehicleFacade.getSpawnableFolder():FindFirstChild(vehicleName) :: Model?
	assert(vehicle)

	VehicleSpawnFacade.requestSpawn(vehicle, spawnCframe)
end

function funcs.handleAdminVehicleDelete(player: Player, vehicle: Model)
	assert(typeof(vehicle) == "Instance")
	assert(vehicle:IsA("Model"))
	log:debug("Handling admin vehicle delete event for player {}", player.Name)

	local character: Model? = player.Character
	assert(character)
	local currentTool = character:FindFirstChildOfClass("Tool")
	assert(currentTool and currentTool:HasTag(VehicleSystemConfig.VehicleDeleterToolTag))

	assert(VehicleFacade.validateVehicle(vehicle))
	vehicle:Destroy()
end

return module
