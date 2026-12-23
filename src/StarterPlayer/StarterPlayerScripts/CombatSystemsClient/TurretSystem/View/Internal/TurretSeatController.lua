--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local TurretSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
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

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	CharacterFacade.observe(scope, funcs.handleCharacterAdded)
end

-- INTERNAL FUNCTIONS
function funcs.handleCharacterAdded(newCharacter: Model, scope: ApplicationService.Scope)
	character = newCharacter
	humanoid = character:WaitForChild("Humanoid") :: Humanoid
	scope.add(funcs.clearSeat)

	-- SUBSCRIPTIONS
	scope.listen(humanoid.Seated, funcs.handleHumanoidSeated)
end

function funcs.clearSeat()
	if not currentSeat then return end
	TurretClientFacade.setTurretView(nil, nil)
	currentSeat = nil
	VehicleSystemConfig.ShowToolsCallback(character, humanoid)
	ProximityPromptService.Enabled = true
end

function funcs.handleHumanoidSeated(active: boolean, seat: BasePart?)
	if not active then
		funcs.clearSeat()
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
