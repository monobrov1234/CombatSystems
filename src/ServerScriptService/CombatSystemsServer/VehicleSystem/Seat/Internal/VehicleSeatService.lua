--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ConnectionCleaner = require(CombatSystemsShared.Utils.ConnectionCleaner)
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
local owners = {} :: { [Humanoid]: boolean }

-- PUBLIC API
function module.init()
	-- SUBSCRIPTIONS
	VehicleRigEvents.DriverPromptTriggered:connect(funcs.handleDriverPromptTriggered)
	VehicleRigEvents.PassengerPromptTriggered:connect(funcs.handlePassengerPromptTriggered)
	setOwnershipRemote.OnServerEvent:Connect(funcs.handleSetOwnership)
end

-- INTERNAL FUNCTIONS
function funcs.handleDriverPromptTriggered(player: Player, vehicleInfo: VehicleFacade.VehicleInfo, prompt: ProximityPrompt)
	if not funcs.checkVehicleAccessTool(player) then
		local seatConfig = vehicleInfo.VehicleConfig.SeatConfig
		if seatConfig.DriverGroupWhitelist and not PlayerFacade.isInAnyWhitelistedGroup(player, seatConfig.DriverGroupWhitelist) then return end
		if seatConfig.DriverTeamWhitelist and not PlayerTeamCheckUtil.isInAnyWhitelistedTeam(player, seatConfig.DriverTeamWhitelist) then return end
	end

	if not prompt.Parent then return end
	funcs.handlePromptGeneric(player, vehicleInfo, prompt, vehicleInfo.DriverSeat)
end

function funcs.handlePassengerPromptTriggered(player: Player, vehicleInfo: VehicleFacade.VehicleInfo, prompt: ProximityPrompt, seat: Seat)
	if not funcs.checkVehicleAccessTool(player) then
		local seatConfig = vehicleInfo.VehicleConfig.SeatConfig
		if seatConfig.PassengerGroupWhitelist and not PlayerFacade.isInAnyWhitelistedGroup(player, seatConfig.PassengerGroupWhitelist) then return end
		if seatConfig.PassengerTeamWhitelist and not PlayerTeamCheckUtil.isInAnyWhitelistedTeam(player, seatConfig.PassengerTeamWhitelist) then return end
	end

	if not prompt.Parent then return end
	funcs.handlePromptGeneric(player, vehicleInfo, prompt, seat)
end

function funcs.handlePromptGeneric(player: Player, vehicleInfo: VehicleFacade.VehicleInfo, prompt: ProximityPrompt, seat: Seat | VehicleSeat)
	local character: Model? = player.Character
	assert(character)
	if not funcs.trySitPlayer(player, seat) then return end

	prompt.Enabled = false
	local humanoid = character:FindFirstChild("Humanoid") :: Humanoid

	local seatCleaner = ConnectionCleaner.new()

	local function releaseSeat()
		seatCleaner:destroy()
		if prompt.Parent then prompt.Enabled = true end
		if seat == vehicleInfo.DriverSeat then funcs.stopEngineSounds(vehicleInfo) end
	end
	seatCleaner:add(prompt.Destroying:Connect(releaseSeat))

	local function resetPrompt()
		releaseSeat()
		funcs.handleDismount(player, vehicleInfo, seat)
	end

	seatCleaner:add(humanoid.Seated:Connect(function(active: boolean)
		if not active then resetPrompt() end
	end))
	seatCleaner:add(player.CharacterRemoving:Connect(function()
		resetPrompt()
	end))
	seatCleaner:add(Players.PlayerRemoving:Connect(function(playerRemoving: Player)
		if playerRemoving == player then resetPrompt() end
	end))

	funcs.handlePlayerSeated(seatCleaner, vehicleInfo, seat)
end

function funcs.handlePlayerSeated(seatCleaner: ConnectionCleaner.SelfObject, vehicleInfo: VehicleFacade.VehicleInfo, seat: Seat | VehicleSeat)
	if seat ~= vehicleInfo.DriverSeat then return end
	funcs.playSound("Enter", seat)

	local engineIdle = (vehicleInfo.EnginePart :: BasePart):FindFirstChild("EngineIdle") :: Sound?
	if engineIdle then
		engineIdle:Play()
	end

	local engineMove = (vehicleInfo.EnginePart :: BasePart):FindFirstChild("EngineMove") :: Sound?
	if not engineMove then return end

	local seatAsVehicleSeat = seat :: VehicleSeat
	seatCleaner:add(seatAsVehicleSeat:GetPropertyChangedSignal("Throttle"):Connect(function()
		if seatAsVehicleSeat.Throttle ~= 0 then
			engineMove:Play()
		else
			engineMove:Stop()
		end
	end))
end

function funcs.stopEngineSounds(info: VehicleFacade.VehicleInfo)
	local engine = info.EnginePart
	if not engine then return end
	for _, name in { "EngineIdle", "EngineMove" } do
		local sound = engine:FindFirstChild(name)
		if sound and sound:IsA("Sound") then sound:Stop() end
	end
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

	if owners[humanoid] then return end
	primaryPart:SetNetworkOwner(player)
	log:debug("Successfully set player as a network owner for vehicle {}", vehicleModel.Name)

	local ownerCleaner = ConnectionCleaner.new()
	local function releaseOwner()
		ownerCleaner:destroy()
		owners[humanoid] = nil
		if vehicleModel.Parent and primaryPart.Parent then
			primaryPart:SetNetworkOwnershipAuto()
			log:debug("Successfully set auto network owner for vehicle {}", vehicleModel.Name)
		end
	end
	owners[humanoid] = true
	ownerCleaner:add(humanoid.Destroying:Connect(releaseOwner))
	ownerCleaner:add(humanoid.Seated:Connect(function(active)
		if not active then releaseOwner() end
	end))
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
