--!strict

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ApplicationService = require(ReplicatedStorage.CombatSystemsShared.ApplicationService)
local shared = require(ReplicatedStorage.CombatSystemsShared.Components)

-- IMPORTS INTERNAL
local components = require(script.Parent.Components)

-- SUBSCRIPTIONS
game:BindToClose(ApplicationService.shutdown)
script.Destroying:Connect(ApplicationService.shutdown)

ApplicationService.run(shared, components, { ReplicatedStorage, ServerScriptService })
