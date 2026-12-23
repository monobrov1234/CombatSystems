--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ApplicationService = require(ReplicatedStorage.CombatSystemsShared.ApplicationService)
local PlayerFacade = require(ServerScriptService.CombatSystemsServer.Platform.PlayerFacade)
local TurretServerFacade = require(ServerScriptService.CombatSystemsServer.TurretSystem.Platform.TurretServerFacade)

-- IMPORTS INTERNAL
local StationaryViewInitializer = require(script.Parent.ViewInitializer.StationaryViewInitializer)
local VehicleViewInitializer = require(script.Parent.ViewInitializer.VehicleViewInitializer)

-- PUBLIC API
function module.start(scope: ApplicationService.Scope)
	PlayerFacade.observeCharacters(scope, function(player, character, characterScope)
		characterScope.add(function()
			TurretServerFacade.setPlayerTurretView(player, nil, nil)
		end)
		characterScope.spawn(function()
			local humanoid = character:WaitForChild("Humanoid") :: Humanoid

			-- SUBSCRIPTIONS
			characterScope.listen(humanoid.Seated, function(active: boolean, seat: BasePart?)
				funcs.updateView(player, if active then seat else nil)
			end)
			if humanoid.SeatPart then funcs.updateView(player, humanoid.SeatPart) end
		end)
	end)
end

-- INTERNAL FUNCTIONS
function funcs.updateView(player: Player, seat: BasePart?)
	if not seat then
		TurretServerFacade.setPlayerTurretView(player, nil, nil)
		return
	end

	if TurretServerFacade.getPlayerCurrentTurret(player) then return end
	StationaryViewInitializer.initialize(player, seat)
	if TurretServerFacade.getPlayerCurrentTurret(player) then return end
	VehicleViewInitializer.initialize(player, seat)
end

return module
