--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local VehicleSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local CharacterFacade = require(script.Parent.Parent.Parent.Parent.Platform.CharacterFacade)
local ConnectionCleaner = require(CombatSystemsShared.Utils.ConnectionCleaner)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)
local VehicleViewEvents = require(VehicleSystem.Driving.Events.VehicleViewEvents)

-- IMPORTS INTERNAL
local VehicleGuiEvents = require(script.Parent.Parent.Events.VehicleGuiEvents)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player

-- FINALS
local cleaner = ConnectionCleaner.new()

-- STATE
local hudGui: ScreenGui
local container: typeof(game:GetService("StarterGui").CombatSystemsGui.VehicleSystemGui.VehicleHud.Container)

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	CharacterFacade.observe(scope, funcs.handleCharacterAdded)
end

-- INTERNAL FUNCTIONS
function funcs.handleCharacterAdded(_character: Model, scope: ApplicationService.Scope)
	local playerGui = player:WaitForChild("PlayerGui")
	hudGui = playerGui:WaitForChild("CombatSystemsGui"):WaitForChild("VehicleSystemGui"):WaitForChild("VehicleHud") :: ScreenGui
	container = hudGui:WaitForChild("Container") :: typeof(container)
	scope.add(function() cleaner:disconnectAll() end)

	-- SUBSCRIPTIONS
	scope.listen(VehicleViewEvents.VehicleViewSet, funcs.onVehicleViewSet)
	scope.listen(VehicleViewEvents.VehicleViewCleared, funcs.onVehicleViewCleared)
end

function funcs.onVehicleViewSet(vehicleInfo: VehicleFacade.VehicleInfo)
	local vehicleInfoFrame = container.VehicleInfo :: any
	local topInfoBar = vehicleInfoFrame.TopInfoBar
	topInfoBar.VehicleName.Text = vehicleInfo.VehicleModel.Name
	topInfoBar.VehicleDescription.Text = vehicleInfo.VehicleConfig.Description

	local healthBar = vehicleInfoFrame.HealthBar
	local function updateHealthBar()
		local remainingHealthPercentage = vehicleInfo.VehicleObject:getHealth() / vehicleInfo.VehicleObject:getMaxHealth()
		if remainingHealthPercentage > 0.6 then
			healthBar.Value.BackgroundColor3 = healthBar.Value.HighHealth.Value
		elseif remainingHealthPercentage > 0.3 then
			healthBar.Value.BackgroundColor3 = healthBar.Value.MediumHealth.Value
		else
			healthBar.Value.BackgroundColor3 = healthBar.Value.LowHealth.Value
		end

		healthBar.HealthText.Text = tostring(math.round(vehicleInfo.VehicleObject:getHealth() * 10) / 10) .. "/" .. tostring(vehicleInfo.VehicleObject:getMaxHealth())
		healthBar.Value.Size = UDim2.fromScale(vehicleInfo.VehicleObject:getHealth() / vehicleInfo.VehicleObject:getMaxHealth(), 1)
	end
	updateHealthBar()

	cleaner:add(vehicleInfo.VehicleObject.HealthChanged:Connect(function()
		updateHealthBar()
	end))

	cleaner:add(RunService.RenderStepped:Connect(function()
		vehicleInfoFrame.Speed.Text = "SPD: " .. tostring(math.round(vehicleInfo.DriverSeat.AssemblyLinearVelocity.Magnitude)) .. " / " .. tostring(vehicleInfo.VehicleConfig.MovementConfig.MaxSpeed) .. " sps"
	end))

	hudGui.Enabled = true
	VehicleGuiEvents.VehicleHudEnabled:fire()
end

function funcs.onVehicleViewCleared()
	cleaner:disconnectAll()
	hudGui.Enabled = false
	VehicleGuiEvents.VehicleHudDisabled:fire()
end

return module
