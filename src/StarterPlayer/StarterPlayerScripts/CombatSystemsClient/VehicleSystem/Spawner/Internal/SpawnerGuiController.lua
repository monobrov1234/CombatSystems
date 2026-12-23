--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player
local openGuiRemote: RemoteEvent = CombatSystemsShared.VehicleSystem.Events.SpawnerService.ServerToClient.OpenSpawnerGui
local useSpawnerRemote: RemoteEvent = CombatSystemsShared.VehicleSystem.Events.SpawnerService.ClientToServer.UseSpawner

-- STATE
local currentGui: ScreenGui?

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	scope.add(funcs.closeSpawnerGui)

	-- SUBSCRIPTIONS
	scope.listen(openGuiRemote.OnClientEvent, funcs.handleOpenRemote)
end

-- INTERNAL FUNCTIONS
function funcs.handleOpenRemote(spawner: BasePart)
	local config = VehicleFacade.parseSpawnerConfig(spawner)
	funcs.closeSpawnerGui()

	local gui = player.PlayerGui:WaitForChild("CombatSystemsGui"):WaitForChild("VehicleSystemGui")
	local spawnerGui = gui:WaitForChild("Spawner"):WaitForChild("VehicleSpawnerGui")
	local clone = spawnerGui:Clone()
	clone.Container.CloseButton.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then funcs.closeSpawnerGui() end
	end)

	for _, vehicleName: string in ipairs(config.Spawnables) do
		local templateClone = clone.Container.MainFrame.ScrollingFrame.Template:Clone()
		templateClone.Text = vehicleName
		templateClone.Name = vehicleName
		templateClone.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then funcs.handleItemClick(spawner, vehicleName) end
		end)
		templateClone.Visible = true
		templateClone.Parent = clone.Container.MainFrame.ScrollingFrame
	end

	clone.Enabled = true
	clone.Parent = spawnerGui.Parent
	currentGui = clone
end

function funcs.handleItemClick(spawner: BasePart, vehicleName: string)
	useSpawnerRemote:FireServer(spawner, vehicleName)
	funcs.closeSpawnerGui()
end

function funcs.closeSpawnerGui()
	if not currentGui then return end
	currentGui:Destroy()
	currentGui = nil
end

return module
