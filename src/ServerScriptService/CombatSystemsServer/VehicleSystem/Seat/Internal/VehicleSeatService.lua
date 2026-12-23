--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local PlayerFacade = require(ServerScriptService.CombatSystemsServer.Platform.PlayerFacade)
local PlayerTeamCheckUtil = require(CombatSystemsShared.Utils.PlayerTeamCheckUtil)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)
local VehicleRigEvents = require(ServerScriptService.CombatSystemsServer.VehicleSystem.Rig.Events.VehicleRigEvents)
local VehicleSystemConfig = require(CombatSystemsShared.VehicleSystem.VehicleSystemConfig)

-- ROBLOX OBJECTS
local setOwnershipRemote = CombatSystemsShared.VehicleSystem.Events.ClientToServer.SetVehicleOwnership

-- FINALS
local log: Logger.SelfObject = Logger.new("VehicleSeatService")

-- STATE
local lifetime: ApplicationService.Scope

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	lifetime = scope

	-- SUBSCRIPTIONS
	scope.listen(VehicleRigEvents.DriverPromptTriggered, funcs.handleDriverPromptTriggered)
	scope.listen(VehicleRigEvents.PassengerPromptTriggered, funcs.handlePassengerPromptTriggered)
	scope.listen(setOwnershipRemote.OnServerEvent, funcs.handleSetOwnership)
end

-- INTERNAL FUNCTIONS
function funcs.handleDriverPromptTriggered(player: Player, vehicleInfo: VehicleFacade.VehicleInfo, prompt: ProximityPrompt)
	if not funcs.checkVehicleAccessTool(player) then
		local seatConfig = vehicleInfo.VehicleConfig.SeatConfig
		if seatConfig.DriverGroupWhitelist and not PlayerFacade.isInAnyWhitelistedGroup(player, seatConfig.DriverGroupWhitelist) then return end
		if seatConfig.DriverTeamWhitelist and not PlayerTeamCheckUtil.isInAnyWhitelistedTeam(player, seatConfig.DriverTeamWhitelist) then return end
	end

	funcs.handlePromptGeneric(player, vehicleInfo, prompt, vehicleInfo.DriverSeat)
end

function funcs.handlePassengerPromptTriggered(player: Player, vehicleInfo: VehicleFacade.VehicleInfo, prompt: ProximityPrompt, seat: Seat)
	if not funcs.checkVehicleAccessTool(player) then
		local seatConfig = vehicleInfo.VehicleConfig.SeatConfig
		if seatConfig.PassengerGroupWhitelist and not PlayerFacade.isInAnyWhitelistedGroup(player, seatConfig.PassengerGroupWhitelist) then return end
		if seatConfig.PassengerTeamWhitelist and not PlayerTeamCheckUtil.isInAnyWhitelistedTeam(player, seatConfig.PassengerTeamWhitelist) then return end
	end

	funcs.handlePromptGeneric(player, vehicleInfo, prompt, seat)
end

function funcs.handlePromptGeneric(player: Player, vehicleInfo: VehicleFacade.VehicleInfo, prompt: ProximityPrompt, seat: Seat | VehicleSeat)
	local character: Model? = player.Character
	assert(character)
	if not funcs.trySitPlayer(player, seat) then return end

	prompt.Enabled = false
	local humanoid = character:FindFirstChild("Humanoid") :: Humanoid

	local cleaner = lifetime.child(prompt)
	local cleaned = false

	local function resetPrompt()
		if cleaned then return end
		cleaned = true
		prompt.Enabled = true
		cleaner.destroy()
		funcs.handleDismount(player, vehicleInfo, seat)
	end

	cleaner.listen(humanoid.Seated, function(active: boolean)
		if not active then resetPrompt() end
	end)
	cleaner.listen(player.CharacterRemoving, function()
		resetPrompt()
	end)
	cleaner.listen(Players.PlayerRemoving, function(playerRemoving: Player)
		if playerRemoving == player then resetPrompt() end
	end)

	funcs.handlePlayerSeated(player, vehicleInfo, seat)
end

function funcs.handlePlayerSeated(player: Player, vehicleInfo: VehicleFacade.VehicleInfo, seat: Seat | VehicleSeat)
	if seat ~= vehicleInfo.DriverSeat then return end
	funcs.playSound("Enter", seat)

	local engineIdle = (vehicleInfo.EnginePart :: BasePart):FindFirstChild("EngineIdle") :: Sound?
	if engineIdle then engineIdle:Play() end

	local engineMove = (vehicleInfo.EnginePart :: BasePart):FindFirstChild("EngineMove") :: Sound?
	if not engineMove then return end

	local seatAsVehicleSeat = seat :: VehicleSeat
	local occupant = seatAsVehicleSeat.Occupant
	assert(occupant)

	local seatScope = lifetime.child(seatAsVehicleSeat)
	seatScope.listen(seatAsVehicleSeat.Changed, function(property: string)
		if seatAsVehicleSeat.Occupant ~= occupant then
			engineMove:Stop()
			seatScope.destroy()
			return
		end

		if property ~= "Throttle" then return end

		if seatAsVehicleSeat.Throttle ~= 0 then
			engineMove:Play()
		else
			engineMove:Stop()
		end
	end)
end

function funcs.handleDismount(player: Player, vehicleInfo: VehicleFacade.VehicleInfo, seat: Seat | VehicleSeat)
	local dismountPart: BasePart
	if seat == vehicleInfo.DriverSeat then
		dismountPart = vehicleInfo.DismountPart
	else
		dismountPart = (seat :: any):FindFirstChild("DismountPart")
	end

	if dismountPart and dismountPart.Parent then
		local character: Model? = player.Character
		if character then
			local humanoidRootPart: Instance? = character:FindFirstChild("HumanoidRootPart")
			if humanoidRootPart and humanoidRootPart:IsA("BasePart") then humanoidRootPart:PivotTo(dismountPart.CFrame) end
		end
	end

	if seat ~= vehicleInfo.DriverSeat then return end
	funcs.playSound("Dismount", seat)

	local enginePart: BasePart? = vehicleInfo.EnginePart
	if enginePart then
		local engineIdle = enginePart:FindFirstChild("EngineIdle") :: Sound?
		if engineIdle then engineIdle:Stop() end
	end
end

function funcs.handleSetOwnership(player: Player)
	log:debug("Handling set vehicle ownership event for player {}", player.Name)

	local character: Model? = player.Character
	assert(character)
	local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
	assert(humanoid and humanoid:GetState() ~= Enum.HumanoidStateType.Dead)
	local seat: BasePart? = humanoid.SeatPart
	assert(seat and seat:IsA("VehicleSeat"))

	local vehicleModel: Instance? = seat.Parent
	assert(vehicleModel and vehicleModel:IsA("Model") and VehicleFacade.validateVehicle(vehicleModel))
	local primaryPart: BasePart? = vehicleModel.PrimaryPart
	assert(primaryPart)
	VehicleFacade.parseVehicleInfo(vehicleModel)

	primaryPart:SetNetworkOwner(player)
	log:debug("Successfully set player as a network owner for vehicle {}", vehicleModel.Name)

	local seatScope = lifetime.child(humanoid)
	seatScope.listen(humanoid.Seated, function(active: boolean, seatPart: BasePart)
		if active then return end
		seatScope.destroy()

		if vehicleModel.Parent and primaryPart.Parent then
			primaryPart:SetNetworkOwnershipAuto()
			log:debug("Successfully set auto network owner for vehicle {}", vehicleModel.Name)
		end
	end)
end

function funcs.trySitPlayer(player: Player, seat: BasePart): boolean
	assert(seat:IsA("Seat") or seat:IsA("VehicleSeat"))
	if seat.Occupant then return false end

	local character: Model? = player.Character
	if not character then return false end
	local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid:GetState() == Enum.HumanoidStateType.Dead or humanoid.SeatPart then return false end

	if seat:IsA("Seat") then
		seat:Sit(humanoid)
	elseif seat:IsA("VehicleSeat") then
		seat:Sit(humanoid)
	end

	return true
end

function funcs.checkVehicleAccessTool(player: Player): boolean
	local character: Model? = player.Character
	assert(character)
	local vehicleAccessTool: Tool? = character:FindFirstChildOfClass("Tool")
	return (vehicleAccessTool and vehicleAccessTool:HasTag(VehicleSystemConfig.VehicleAccessToolTag)) or false
end

function funcs.playSound(soundName: string, soundParent: Instance)
	local sound = soundParent:FindFirstChild(soundName) :: Sound?
	if not sound then return end
	assert(sound:IsA("Sound"))
	sound:Play()
end

return module
