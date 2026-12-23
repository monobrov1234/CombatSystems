--!strict

local module = {}
local funcs = {}

-- IMPORTS
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local PlayerFacade = require(ServerScriptService.CombatSystemsServer.Platform.PlayerFacade)
local PlayerTeamCheckUtil = require(CombatSystemsShared.Utils.PlayerTeamCheckUtil)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)
local VehicleSpawnerConfig = require(CombatSystemsShared.VehicleSystem.VehicleSpawnerConfig)
local VehicleSystemConfig = require(CombatSystemsShared.VehicleSystem.VehicleSystemConfig)

-- IMPORTS INTERNAL
local VehicleSpawnService = require(script.Parent.VehicleSpawnService)

-- ROBLOX OBJECTS
local openGuiRemote: RemoteEvent = CombatSystemsShared.VehicleSystem.Events.SpawnerService.ServerToClient.OpenSpawnerGui
local useSpawnerRemote: RemoteEvent = CombatSystemsShared.VehicleSystem.Events.SpawnerService.ClientToServer.UseSpawner

-- STATE
local lifetime: ApplicationService.Scope
local spawnerDelayMap = {} :: { [BasePart]: number }

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	lifetime = scope

	-- SUBSCRIPTIONS
	scope.listen(useSpawnerRemote.OnServerEvent, funcs.handleUseSpawner)
end

function module.start(scope: ApplicationService.Scope)
	funcs.rigAllSpawners()
end

function module.destroy()
	table.clear(spawnerDelayMap)
end

-- INTERNAL FUNCTIONS
function funcs.handleSpawnerTriggered(player: Player, spawner: BasePart, config: VehicleFacade.SpawnerConfig)
	if not funcs.checkPlayer(player, config) then return end
	if funcs.checkSpawnerOnCooldown(spawner, config) then return end
	openGuiRemote:FireClient(player, spawner)
end

function funcs.handleUseSpawner(player: Player, spawner: BasePart, vehicleName: string)
	assert(typeof(player) == "Instance" and typeof(spawner) == "Instance" and typeof(vehicleName) == "string")
	assert(spawner:IsA("BasePart"))

	local config: VehicleFacade.SpawnerConfig = VehicleFacade.parseSpawnerConfig(spawner)
	assert(table.find(config.Spawnables, vehicleName))

	if not funcs.checkPlayer(player, config) then return end
	if funcs.checkSpawnerOnCooldown(spawner, config) then return end

	local character: Model? = player.Character
	if not character then return end
	local rootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	assert(rootPart and rootPart:IsA("BasePart"))

	local distance = (spawner.Position - rootPart.Position).Magnitude
	if distance > config.MaxUseDistance then return end

	local vehicleModel = VehicleFacade.getSpawnableFolder():FindFirstChild(vehicleName) :: Model
	assert(vehicleModel, "Spawnable vehicle model not found in workspace")

	local _, volume = vehicleModel:GetBoundingBox()
	assert(volume)

	local offset = CFrame.new(volume.Z / 2, volume.Y / 2, 0)
	offset *= CFrame.new(config.PositionOffset)
	offset *= CFrame.fromOrientation(math.rad(config.RotationOffset.X), math.rad(config.RotationOffset.Y), math.rad(config.RotationOffset.Z))
	local spawnCFrame = spawner.CFrame * offset

	local parts: { BasePart } = workspace:GetPartBoundsInBox(spawnCFrame, volume)
	for _, part: BasePart in ipairs(parts) do
		local currentAncestor: Instance = part
		while currentAncestor.Parent do
			if currentAncestor:IsA("Model") and VehicleFacade.validateVehicle(currentAncestor) then
				if config.ForceDestroyObstruction then
					currentAncestor:Destroy()
					break
				else
					local seat: VehicleSeat? = currentAncestor:FindFirstChildOfClass("VehicleSeat")
					assert(seat)

					if not seat.Occupant then
						currentAncestor:Destroy()
						break
					else
						return
					end
				end
			end
			currentAncestor = currentAncestor.Parent
		end
	end

	VehicleSpawnService.requestSpawn(vehicleModel, spawnCFrame)

	spawnerDelayMap[spawner] = os.clock()
	spawner.Color = config.DisabledColor
	lifetime.delay(config.Delay, function()
		spawner.Color = config.EnabledColor :: Color3
	end)
end

function funcs.rigAllSpawners()
	for _, spawner: Instance in ipairs(CollectionService:GetTagged(VehicleSpawnerConfig.Tag)) do
		assert(spawner:IsA("BasePart"))

		local config = VehicleFacade.parseSpawnerConfig(spawner)
		local prompt: ProximityPrompt = VehicleSystemConfig.BasePrompt:Clone()
		prompt.ObjectText = spawner.Name
		prompt.ActionText = "Open menu"
		prompt.HoldDuration = VehicleSpawnerConfig.PromptDuration
		local promptScope = lifetime.own(prompt)
		promptScope.listen(prompt.Triggered, function(player: Player)
			funcs.handleSpawnerTriggered(player, spawner, config)
		end)
		prompt.Parent = spawner
	end
end

function funcs.checkPlayer(player: Player, config: VehicleFacade.SpawnerConfig): boolean
	if config.GroupWhitelist and not PlayerFacade.isInAnyWhitelistedGroup(player, config.GroupWhitelist) then return false end
	if config.TeamWhitelist and not PlayerTeamCheckUtil.isInAnyWhitelistedTeam(player, config.TeamWhitelist) then return false end
	return true
end

function funcs.checkSpawnerOnCooldown(spawner: BasePart, config: VehicleFacade.SpawnerConfig): boolean
	local lastSpawnTime: number? = spawnerDelayMap[spawner]
	if not lastSpawnTime then return false end
	return os.clock() - lastSpawnTime < config.Delay
end

return module
