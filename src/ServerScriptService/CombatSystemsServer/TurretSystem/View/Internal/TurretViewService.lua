--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local TurretServerFacade = require(ServerScriptService.CombatSystemsServer.TurretSystem.Platform.TurretServerFacade)

-- IMPORTS INTERNAL
local StationaryViewInitializer = require(script.Parent.ViewInitializer.StationaryViewInitializer)
local VehicleViewInitializer = require(script.Parent.ViewInitializer.VehicleViewInitializer)

-- PUBLIC API
function module.start()
	for _, player in ipairs(Players:GetPlayers()) do
		funcs.hookSeated(player)
	end

	-- SUBSCRIPTIONS
	Players.PlayerAdded:Connect(funcs.hookSeated)
end

-- INTERNAL FUNCTIONS
function funcs.hookSeated(player: Player)
	local function hookCharacter(character: Model)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid

		-- SUBSCRIPTIONS
		humanoid.Seated:Connect(function(_active: boolean, seat: BasePart?)
			if not seat then TurretServerFacade.setPlayerTurretView(player, nil, nil) end
		end)
		for _, initialize in { StationaryViewInitializer.initialize, VehicleViewInitializer.initialize } do
			humanoid.Seated:Connect(function(_active: boolean, seat: BasePart?)
				if not seat then return end
				if TurretServerFacade.getPlayerCurrentTurret(player) then return end
				initialize(player, seat)
			end)
		end
	end

	if player.Character then hookCharacter(player.Character) end

	-- SUBSCRIPTIONS
	player.CharacterAdded:Connect(hookCharacter)
end

return module
