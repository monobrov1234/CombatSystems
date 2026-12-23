--!strict

local module = {}

-- IMPORTS
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TurretFacade = require(ReplicatedStorage.CombatSystemsShared.TurretSystem.TurretFacade)
local TurretServerFacade = require(ServerScriptService.CombatSystemsServer.TurretSystem.Platform.TurretServerFacade)
local TurretSystemConfig = require(ReplicatedStorage.CombatSystemsShared.TurretSystem.TurretSystemConfig)

-- PUBLIC API
function module.initialize(player: Player, seat: BasePart)
	if not seat.Parent or not seat.Parent:IsA("Model") then return end
	local turretModel: Model = seat.Parent

	local stationary = false
	for _, folder: Instance in ipairs(CollectionService:GetTagged(TurretSystemConfig.StationaryFolderTag)) do
		if folder:IsAncestorOf(turretModel) then
			stationary = true
			break
		end
	end
	if not stationary then return end

	local turretInfo: TurretFacade.TurretInfo = TurretFacade.parseTurretInfo(turretModel)
	TurretServerFacade.setPlayerTurretView(player, turretInfo)
end

return module
