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
local TurretFacade = require(CombatSystemsShared.TurretSystem.TurretFacade)
local TurretRigEvents = require(ServerScriptService.CombatSystemsServer.TurretSystem.Rig.Events.TurretRigEvents)
local VehicleSystemConfig = require(CombatSystemsShared.VehicleSystem.VehicleSystemConfig)

-- FINALS
local log: Logger.SelfObject = Logger.new("TurretSeatService")

-- STATE
local lifetime: ApplicationService.Scope

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	lifetime = scope

	-- SUBSCRIPTIONS
	scope.listen(TurretRigEvents.SeatPromptTriggered, funcs.handleSeatPromptTriggered)
end

-- INTERNAL FUNCTIONS
function funcs.handleSeatPromptTriggered(player: Player, turretInfo: TurretFacade.TurretInfo, prompt: ProximityPrompt)
	log:debug("Handling turret prompt seat triggered for {} on {}", player.Name, turretInfo.TurretModel.Name)

	local character = player.Character :: Model
	local vehicleAccessTool: Tool? = character:FindFirstChildOfClass("Tool")
	if not vehicleAccessTool or not vehicleAccessTool:HasTag(VehicleSystemConfig.VehicleAccessToolTag) then
		local seatConfig = turretInfo.TurretConfig.SeatConfig
		if seatConfig.GroupWhitelist and not PlayerFacade.isInAnyWhitelistedGroup(player, seatConfig.GroupWhitelist) then return end
		if seatConfig.TeamWhitelist and not PlayerTeamCheckUtil.isInAnyWhitelistedTeam(player, seatConfig.TeamWhitelist) then return end
	end

	local seat: BasePart? = turretInfo.TurretSeat
	assert(seat) -- should never happen
	if funcs.trySitPlayer(player, seat) then
		log:debug("Sit success for {}", player.Name)

		prompt.Enabled = false
		local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
		assert(humanoid)

		local cleaner = lifetime.child(prompt)
		local cleaned = false
		local function resetPrompt()
			if cleaned then return end
			cleaned = true
			prompt.Enabled = true
			cleaner.destroy()
			funcs.handleDismount(player, seat)
		end

		cleaner.listen(humanoid.Seated, function(active)
			if not active then resetPrompt() end
		end)
		cleaner.listen(player.CharacterRemoving, function()
			resetPrompt()
		end)
		cleaner.listen(Players.PlayerRemoving, function(playerRemoving: Player)
			if playerRemoving == player then resetPrompt() end
		end)
	end
end

function funcs.handleDismount(player: Player, seat: BasePart)
	log:debug("Handling turret seat dismount for {}", player.Name)

	local dismountPart = seat:FindFirstChild("DismountPart") :: BasePart?
	if dismountPart and dismountPart:IsA("BasePart") then
		local character: Model? = player.Character
		if character then
			local humanoidRootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if humanoidRootPart and humanoidRootPart:IsA("BasePart") then
				humanoidRootPart:PivotTo(dismountPart.CFrame)
			end
		end
	end
end

function funcs.trySitPlayer(player: Player, seat: BasePart): boolean
	assert(seat:IsA("Seat") or seat:IsA("VehicleSeat"))
	if seat.Occupant then return false end -- someone is already sitting in this seat

	local character: Model? = player.Character
	if not character then return false end
	local humanoid: Humanoid? = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid:GetState() == Enum.HumanoidStateType.Dead or humanoid.SeatPart then return false end -- player is already sitting in some seat

	if seat:IsA("Seat") then
		seat:Sit(humanoid)
	elseif seat:IsA("VehicleSeat") then
		seat:Sit(humanoid)
	end

	return true
end

return module
