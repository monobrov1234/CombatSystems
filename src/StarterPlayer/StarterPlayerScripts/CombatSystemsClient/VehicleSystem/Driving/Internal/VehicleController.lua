--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local CombatSystemsClient = script.Parent.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local CharacterFacade = require(CombatSystemsClient.Platform.CharacterFacade)
local ConnectionCleaner = require(CombatSystemsShared.Utils.ConnectionCleaner)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local MovementFacade = require(CombatSystemsClient.MovementSystem.MovementFacade)
local TurretClientFacade = require(CombatSystemsClient.TurretSystem.Platform.TurretClientFacade)
local TurretFacade = require(CombatSystemsShared.TurretSystem.TurretFacade)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)
local VehicleSystemConfig = require(CombatSystemsShared.VehicleSystem.VehicleSystemConfig)

-- IMPORTS INTERNAL
local VehicleViewController = require(script.Parent.VehicleViewController)
local VehicleViewEvents = require(script.Parent.Parent.Events.VehicleViewEvents)

-- ROBLOX OBJECTS
local ownershipRemote = CombatSystemsShared.VehicleSystem.Events.ClientToServer.SetVehicleOwnership

-- TYPES
type VehicleController = {
	handleSeated: (vehicleInfo: VehicleFacade.VehicleInfo) -> (),
	driveLoop: (deltaTime: number) -> (),
	handleDismount: () -> (),
}

-- FINALS
local log: Logger.SelfObject = Logger.new("VehicleController")
local cleaner = ConnectionCleaner.new()
local controllerMapping: { [string]: VehicleController } = {
	["Normal"] = require(script.Parent.TypeControllers.NormalVehicleController),
	["Tracked"] = require(script.Parent.TypeControllers.TrackedVehicleController),
}

-- STATE
local character: Model
local humanoid: Humanoid
local rootPart: BasePart
local vehicleInfo: VehicleFacade.VehicleInfo
local currentSeat = (nil :: any) :: Seat | VehicleSeat
local vehicleController: VehicleController
local turretModel: Model?

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	CharacterFacade.observe(scope, funcs.handleCharacterAdded)
end

-- INTERNAL FUNCTIONS
function funcs.handleCharacterAdded(newCharacter: Model, scope: ApplicationService.Scope)
	character = newCharacter
	rootPart = character:WaitForChild("HumanoidRootPart") :: BasePart
	humanoid = character:WaitForChild("Humanoid") :: Humanoid
	scope.add(funcs.resetVehicle)

	-- SUBSCRIPTIONS
	scope.listen(humanoid.Seated, funcs.handleHumanoidSeated)
end

function funcs.resetVehicle()
	if vehicleInfo then
		if vehicleController and currentSeat == vehicleInfo.DriverSeat then vehicleController.handleDismount() end
		funcs.clearVehicle()
	end
	cleaner:disconnectAll()
end

function funcs.handleHumanoidSeated(active: boolean, seat: Seat | VehicleSeat)
	if not active and vehicleInfo then
		log:debug("Dismount called")
		funcs.dismountPlayer()
		if vehicleController then vehicleController.handleDismount() end
		funcs.clearVehicle()
		return
	end

	if not seat or not seat.Parent or not seat.Parent:IsA("Model") then return end
	if not VehicleFacade.validateVehicle(seat.Parent) then return end
	log:debug("Handling seated event on seat {}", seat.Name)

	local info = VehicleFacade.parseVehicleInfo(seat.Parent)
	VehicleViewController.setVehicleView(info)

	if seat == info.DriverSeat then
		log:debug("Is a driver seat")
		local controller = controllerMapping[info.VehicleConfig.ConfigType]
		assert(controller, "No vehicle controller implementation found for vehicle type")

		vehicleController = controller
		vehicleController.handleSeated(info)

		cleaner:add(RunService.PostSimulation:Connect(vehicleController.driveLoop))
		ownershipRemote:FireServer()

		workspace.CurrentCamera.CameraSubject = info.Camera or humanoid

		if info.VehicleConfig.HasDriverTurret then
			local turrets: { Model } = TurretFacade.findDescendantTurrets(info.VehicleModel)
			local foundDriverTurret = false
			for _, turret: Model in ipairs(turrets) do
				if TurretFacade.findTurretSeat(turret) then continue end -- is a stationary turret, skip
				turretModel = turret
				TurretClientFacade.setTurretView(turret, { info.VehicleModel })
				foundDriverTurret = true
				break
			end

			assert(foundDriverTurret, "Vehicle config has HasDriverTurret set to true, but no driver turret was found")
		end

		VehicleViewEvents.DriverToolsVisibilityChanged:fire(false)
		VehicleSystemConfig.HideToolsCallback(character, humanoid)
	end

	vehicleInfo = info
	currentSeat = seat
	ProximityPromptService.Enabled = false
	log:debug("State set successfuly")
end

function funcs.clearVehicle()
	log:debug("Clearing state...")
	VehicleViewController.setVehicleView(nil)

	if currentSeat == vehicleInfo.DriverSeat then
		log:debug("Clearing driver seat state...")
		if turretModel then
			TurretClientFacade.setTurretView(nil, nil)
			turretModel = nil
		end

		cleaner:disconnectAll()
		VehicleViewEvents.DriverToolsVisibilityChanged:fire(true)
		VehicleSystemConfig.ShowToolsCallback(character, humanoid)
	end

	vehicleInfo = nil :: any
	ProximityPromptService.Enabled = true
	log:debug("State cleared successfully")
end

function funcs.dismountPlayer()
	local dismountPart: BasePart
	if currentSeat == vehicleInfo.DriverSeat then
		dismountPart = vehicleInfo.DismountPart
	else
		dismountPart = (currentSeat :: any):FindFirstChild("DismountPart")
	end
	if dismountPart and dismountPart.Parent then
		rootPart:PivotTo(dismountPart.CFrame)
		log:debug("Pivoted to the dismount part successfully")
	else
		log:debug("Dismount part not found!")
	end

	MovementFacade.setSprinting(false)
end

return module
