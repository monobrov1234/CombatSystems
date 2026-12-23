--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local GuiService = game:GetService("GuiService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local VehicleFacade = require(CombatSystemsShared.VehicleSystem.VehicleFacade)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player
local spawnRemote: RemoteEvent = CombatSystemsShared.VehicleSystem.Events.AdminTools.ClientToServer.SpawnVehicle

-- TYPES
type PlacementState = "None" | "PickPosition" | "PickDirection"
type Scope = ApplicationService.Scope

-- FINALS
local MAX_DIR_DISTANCE = 30
local RAY_DISTANCE = 1000

-- STATE
local lifetime: Scope
local buttons: Scope?
local placement: Scope?
local spawnerGuiTemplate: typeof(player.PlayerGui.CombatSystemsGui.VehicleSystemGui.AdminTools.VehicleSpawnerToolGui)
local placementState: PlacementState = "None"
local selectedVehicle: string?
local originPosition: Vector3?

local previewPart: Part?

local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude
raycastParams.IgnoreWater = true

-- PUBLIC API
function module.equip(scope: Scope)
	local playerGui = player:WaitForChild("PlayerGui")
	local adminTools = playerGui:WaitForChild("CombatSystemsGui"):WaitForChild("VehicleSystemGui"):WaitForChild("AdminTools")
	spawnerGuiTemplate = adminTools:WaitForChild("VehicleSpawnerToolGui") :: typeof(spawnerGuiTemplate)
	lifetime = scope
	scope.add(funcs.handleToolUnequipped)
	funcs.openSpawnerGui()
end

-- INTERNAL FUNCTIONS
function funcs.handleToolUnequipped()
	funcs.closeSpawnerGui()
	funcs.stopPlacement(false)
end

function funcs.handleWorldClick(input: InputObject, gameProcessedEvent: boolean)
	if gameProcessedEvent then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end

	if placementState == "PickPosition" then
		local point = funcs.getMouseWorldPoint()
		if not point then return end

		originPosition = point
		placementState = "PickDirection"

		funcs.ensurePreview()
		funcs.updatePreview()
		return
	end

	if placementState == "PickDirection" then
		if not selectedVehicle then return end
		if not originPosition then return end

		local mousePoint = funcs.getMouseWorldPoint()
		if not mousePoint then return end

		local dir = mousePoint - originPosition
		if dir.Magnitude < 0.1 then return end

		local clampedDir = dir.Unit * math.min(dir.Magnitude, MAX_DIR_DISTANCE)
		funcs.fireSpawn(selectedVehicle, originPosition, clampedDir)
		funcs.stopPlacement(true)
	end
end

function funcs.openSpawnerGui()
	funcs.setCancelVisible(false)

	local gui = spawnerGuiTemplate
	local menu = lifetime.child()
	buttons = menu

	for _, child: Instance in ipairs(gui.Container.MainFrame.ScrollingFrame:GetChildren()) do
		if not child:IsA("TextButton") then continue end
		if child.Visible then
			child:Destroy()
		end
	end

	for _, vehicleName: string in ipairs(funcs.getVehicleNames()) do
		local templateClone = gui.Container.MainFrame.ScrollingFrame.Template:Clone()
		templateClone.Text = vehicleName
		templateClone.Name = vehicleName
		menu.own(templateClone).listen(templateClone.InputBegan, function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				funcs.beginPlacement(vehicleName)
			end
		end)
		templateClone.Visible = true
		templateClone.Parent = gui.Container.MainFrame.ScrollingFrame
	end

	gui.Container.Visible = true
	gui.Enabled = true
end

function funcs.closeSpawnerGui()
	if buttons then buttons.destroy() end
	buttons = nil
	spawnerGuiTemplate.Container.Visible = false
end

function funcs.setCancelVisible(visible: boolean)
	spawnerGuiTemplate.Cancel.Visible = visible
end

function funcs.beginPlacement(vehicleName: string)
	funcs.closeSpawnerGui()

	placementState = "PickPosition"
	selectedVehicle = vehicleName
	originPosition = nil

	funcs.disconnectPlacement()
	funcs.destroyPreview()

	funcs.setCancelVisible(true)

	local current = lifetime.child()
	placement = current

	-- SUBSCRIPTIONS
	current.listen(UserInputService.InputBegan, funcs.handleWorldClick)
	current.listen(RunService.RenderStepped, funcs.updatePreview)
	current.listen(spawnerGuiTemplate.Cancel.InputBegan, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			funcs.stopPlacement(true)
		end
	end)
end

function funcs.stopPlacement(reopenMenu: boolean)
	placementState = "None"
	selectedVehicle = nil
	originPosition = nil

	funcs.disconnectPlacement()
	funcs.destroyPreview()
	funcs.setCancelVisible(false)

	if reopenMenu then
		funcs.openSpawnerGui()
	end
end

function funcs.disconnectPlacement()
	if placement then placement.destroy() end
	placement = nil
end

function funcs.fireSpawn(vehicleName: string, position: Vector3, direction: Vector3)
	local flat = Vector3.new(direction.X, 0, direction.Z)
	if flat.Magnitude < 0.1 then
		flat = Vector3.new(0, 0, -1)
	end

	local spawnCFrame = CFrame.lookAt(position, position + flat.Unit) * CFrame.new(0, 5, 0)
	spawnRemote:FireServer(vehicleName, spawnCFrame)
end

function funcs.updatePreview()
	if placementState ~= "PickDirection" then return end
	if not originPosition then return end

	local mousePoint = funcs.getMouseWorldPoint()
	if not mousePoint then return end

	local dir = mousePoint - originPosition
	local mag = dir.Magnitude
	if mag < 0.1 then
		if previewPart then
			previewPart.Transparency = 1
		end
		return
	end

	local clamped = math.min(mag, MAX_DIR_DISTANCE)
	local unit = dir.Unit
	local target = originPosition + unit * clamped
	local midpoint = (originPosition + target) * 0.5

	funcs.ensurePreview()

	local part = previewPart :: Part
	part.Transparency = 0.35
	part.Size = Vector3.new(0.25, 0.25, clamped)
	part.CFrame = CFrame.lookAt(midpoint, target)
end

function funcs.destroyPreview()
	if not previewPart then return end
	previewPart:Destroy()
	previewPart = nil
end

function funcs.ensurePreview()
	if previewPart then return end

	local part = Instance.new("Part")
	part.Name = "ToolVehicleSpawnDirection"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.Neon
	part.Transparency = 0.35
	part.Color = Color3.fromRGB(0, 255, 0)
	part.Size = Vector3.new(0.25, 0.25, 0.25)
	part.Parent = Workspace

	previewPart = part
end

function funcs.getMouseWorldPoint(): Vector3?
	local camera = Workspace.CurrentCamera
	if not camera then return nil end

	local mousePos = UserInputService:GetMouseLocation()
	local inset = GuiService:GetGuiInset()
	local unitRay = camera:ScreenPointToRay(mousePos.X - inset.X, mousePos.Y - inset.Y)

	local ignoreList: { Instance } = {}
	if player.Character then table.insert(ignoreList, player.Character) end
	if previewPart then
		table.insert(ignoreList, previewPart)
	end

	raycastParams.FilterDescendantsInstances = ignoreList

	local result = Workspace:Raycast(unitRay.Origin, unitRay.Direction * RAY_DISTANCE, raycastParams)
	if result then
		return result.Position
	end

	return unitRay.Origin + unitRay.Direction * 200
end

function funcs.getVehicleNames(): { string }
	local result: { string } = {}
	for _, obj: Instance in ipairs(VehicleFacade.getSpawnableFolder():GetChildren()) do
		if obj:IsA("Model") then
			table.insert(result, obj.Name)
		end
	end

	table.sort(result)
	return result
end

return module
