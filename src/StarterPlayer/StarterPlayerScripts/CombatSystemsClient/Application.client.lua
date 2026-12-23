--!strict

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ApplicationService = require(ReplicatedStorage.CombatSystemsShared.ApplicationService)
local shared = require(ReplicatedStorage.CombatSystemsShared.Components)

-- IMPORTS INTERNAL
local components = require(script.Parent.Components)

-- SUBSCRIPTIONS
script.Destroying:Connect(ApplicationService.shutdown)
Players.PlayerRemoving:Connect(function(player)
	if player == Players.LocalPlayer then ApplicationService.shutdown() end
end)

ApplicationService.run(shared, components, { ReplicatedStorage, script.Parent.Parent })
