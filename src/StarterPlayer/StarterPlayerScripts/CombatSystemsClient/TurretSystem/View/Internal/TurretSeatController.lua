--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local TurretSystem = script.Parent.Parent.Parent
local ConnectionCleaner = require(CombatSystemsShared.Utils.ConnectionCleaner)
local CharacterFacade = require(script.Parent.Parent.Parent.Parent.Platform.CharacterFacade)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local TurretClientFacade = require(TurretSystem.Platform.TurretClientFacade)
local TurretFacade = require(CombatSystemsShared.TurretSystem.TurretFacade)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)
local VehicleSystemConfig = require(CombatSystemsShared.VehicleSystem.VehicleSystemConfig)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player

-- FINALS
local log: Logger.SelfObject = Logger.new("TurretSeatScanner")

-- STATE
local character: Model
local humanoid: Humanoid
local currentSeat: BasePart?
local cleaner = ConnectionCleaner.new()

-- PUBLIC API
function module.init()
	-- SUBSCRIPTIONS
	CharacterFacade.onSpawn(funcs.handleCharacterAdded)
end

-- INTERNAL FUNCTIONS
function funcs.handleCharacterAdded(newCharacter: Model)
	cleaner:disconnectAll()
	character = newCharacter
	humanoid = character:WaitForChild("Humanoid") :: Humanoid

	-- SUBSCRIPTIONS
	cleaner:add(humanoid.Seated:Connect(funcs.handleHumanoidSeated))
end

function funcs.handleHumanoidSeated(active: boolean, seat: BasePart?)
	if not active and currentSeat then
		log:debug("Handling dismount event on turret")
		TurretClientFacade.setTurretView(nil, nil)
		currentSeat = nil
		VehicleSystemConfig.ShowToolsCallback(character, humanoid)
		ProximityPromptService.Enabled = true
		return
	end

	if not seat then return end
	local turretModel = seat.Parent :: Model?
	if not turretModel or not turretModel:IsA("Model") then return end
	if not TurretFacade.validateTurret(turretModel) then return end

	log:debug("Handling seated event on turret {}", turretModel.Name)

	local customRayFilters: { Instance }?
	local vehicleInfo = VehicleFacade.findPlayerCurrentVehicle(player)
	if vehicleInfo then customRayFilters = { vehicleInfo.VehicleModel } :: { Instance } end

	TurretClientFacade.setTurretView(turretModel, customRayFilters)
	currentSeat = seat

	VehicleSystemConfig.HideToolsCallback(character, humanoid)
	ProximityPromptService.Enabled = false
end

return module
