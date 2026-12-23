--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CombatSystemsClient = script.Parent.Parent.Parent.Parent
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local TurretSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local ConnectionCleaner = require(CombatSystemsShared.Utils.ConnectionCleaner)
local CursorFacade = require(CombatSystemsClient.MunitionSystem.Cursor.CursorFacade)
local TurretFacade = require(CombatSystemsShared.TurretSystem.TurretFacade)
local TurretSystemConfig = require(CombatSystemsShared.TurretSystem.TurretSystemConfig)
local TurretViewEvents = require(TurretSystem.Platform.Events.TurretViewEvents)

-- FINALS
local cleaner = ConnectionCleaner.new()
local SENSIVITY_DIVIDER = 2

-- STATE
local turretInfo: TurretFacade.TurretInfo?
local initialFOV: number?
local initialSens: number?
local firstPersonMode = false
local firstPersonStep = 1

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(UserInputService.InputBegan, funcs.handleInputBegan)
	scope.listen(TurretViewEvents.TurretViewSet, funcs.handleTurretViewSet)
	scope.listen(TurretViewEvents.TurretViewCleared, funcs.handleTurretViewCleared)
end

function module.destroy()
	cleaner:disconnectAll()
end

-- INTERNAL FUNCTIONS
function funcs.handleTurretViewSet(newTurretInfo: TurretFacade.TurretInfo, customRayFilters: { Instance }?)
	turretInfo = newTurretInfo
end

function funcs.handleTurretViewCleared()
	cleaner:disconnectAll()
	if firstPersonMode then
		funcs.exitFirstPerson()
		firstPersonMode = false
	end
	firstPersonStep = 1
	turretInfo = nil
end

function funcs.handleInputBegan(input: InputObject, gameProcessed: boolean)
	if gameProcessed then return end
	if not turretInfo then return end

	local bindings = TurretSystemConfig.KeyBindings.FirstPersonMode
	if input.KeyCode == bindings.ToggleKey then
		funcs.toggleFirstPerson()
	elseif input.KeyCode == bindings.ZoomInKey then
		funcs.zoomInFirstPerson()
	elseif input.KeyCode == bindings.ZoomOutKey then
		funcs.zoomOutFirstPerson()
	end
end

function funcs.updateFirstPersonSensivity()
	assert(initialFOV and initialSens)
	local currentFov = workspace.CurrentCamera.FieldOfView
	local scale = math.tan(math.rad(currentFov / 2)) / math.tan(math.rad(initialFOV / 2))
	UserInputService.MouseDeltaSensitivity = (initialSens / SENSIVITY_DIVIDER) * scale
end

function funcs.toggleFirstPerson()
	firstPersonStep = 1
	firstPersonMode = not firstPersonMode

	local camera = workspace.CurrentCamera
	assert(camera)
	if firstPersonMode then
		CursorFacade.disableCursor()
		initialFOV = camera.FieldOfView
		initialSens = UserInputService.MouseDeltaSensitivity

		assert(initialFOV)
		camera.FieldOfView = initialFOV - funcs.getFirstPersonZoom()
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
		funcs.updateFirstPersonSensivity()

		cleaner:add(RunService.PreRender:Connect(function()
			if turretInfo and firstPersonMode then
				camera.CFrame = CFrame.new(turretInfo.CameraFirstPerson.CFrame.Position) * CFrame.fromOrientation(camera.CFrame:ToOrientation())
			end
		end))
	else
		cleaner:disconnectAll()
		funcs.exitFirstPerson()
	end
end

function funcs.exitFirstPerson()
	if initialFOV then workspace.CurrentCamera.FieldOfView = initialFOV end
	if initialSens then UserInputService.MouseDeltaSensitivity = initialSens end
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	CursorFacade.enableCursor()
end

function funcs.zoomInFirstPerson()
	if not firstPersonMode then return end
	assert(turretInfo and initialFOV)

	local steps = turretInfo.TurretConfig.ZoomConfig.ZoomSteps
	if firstPersonStep < #steps then
		firstPersonStep += 1
	end

	workspace.CurrentCamera.FieldOfView = initialFOV - funcs.getFirstPersonZoom()
	funcs.updateFirstPersonSensivity()
end

function funcs.zoomOutFirstPerson()
	if not firstPersonMode then return end
	assert(initialFOV)

	if firstPersonStep > 1 then
		firstPersonStep -= 1
	end

	workspace.CurrentCamera.FieldOfView = initialFOV - funcs.getFirstPersonZoom()
	funcs.updateFirstPersonSensivity()
end

function funcs.getFirstPersonZoom(): number
	assert(turretInfo)
	local steps = turretInfo.TurretConfig.ZoomConfig.ZoomSteps
	if firstPersonStep < 1 or firstPersonStep > #steps then
		return 0
	else
		return steps[firstPersonStep]
	end
end

return module
