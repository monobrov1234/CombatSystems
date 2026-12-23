--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TurretFacade = require(ReplicatedStorage.CombatSystemsShared.TurretSystem.TurretFacade)
local TurretServerFacade = require(ServerScriptService.CombatSystemsServer.TurretSystem.Platform.TurretServerFacade)
local VehicleFacade = require(ReplicatedStorage.CombatSystemsShared.VehicleSystem.VehicleFacade)

-- PUBLIC API
function module.initialize(player: Player, seat: BasePart)
	local vehicleInfo: VehicleFacade.VehicleInfo? = VehicleFacade.findPlayerCurrentVehicle(player)
	if not vehicleInfo then return end

	local turretModel: Model
	if seat == vehicleInfo.DriverSeat then
		if not vehicleInfo.VehicleConfig.HasDriverTurret then return end
		local turrets: { Model } = TurretFacade.findDescendantTurrets(vehicleInfo.VehicleModel)
		for _, turret: Model in ipairs(turrets) do
			if TurretFacade.findTurretSeat(turret) then continue end
			turretModel = turret
			break
		end
	elseif TurretFacade.validateTurret(seat.Parent :: Model) then
		turretModel = seat.Parent :: Model
	else
		return
	end

	assert(turretModel)

	local turretInfo: TurretFacade.TurretInfo = TurretFacade.parseTurretInfo(turretModel)
	TurretServerFacade.setPlayerTurretView(player, turretInfo, { vehicleInfo.VehicleModel })
end

return module
