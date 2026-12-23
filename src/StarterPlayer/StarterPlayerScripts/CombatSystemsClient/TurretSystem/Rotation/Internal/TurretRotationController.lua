--!strict

local module = {}
local funcs = {}

-- IMPORTS
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CombatSystemsClient = script.Parent.Parent.Parent.Parent
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local TurretSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local ConnectionCleaner = require(CombatSystemsShared.Utils.ConnectionCleaner)
local CursorFacade = require(CombatSystemsClient.MunitionSystem.Cursor.CursorFacade)
local TurretClientFacade = require(TurretSystem.Platform.TurretClientFacade)
local TurretFacade = require(CombatSystemsShared.TurretSystem.TurretFacade)
local TurretSystemConfig = require(CombatSystemsShared.TurretSystem.TurretSystemConfig)
local TurretViewEvents = require(TurretSystem.Platform.Events.TurretViewEvents)

-- IMPORTS INTERNAL
local RotationUtil = require(script.Parent.Util.RotationUtil)
local TraverseUtil = require(script.Parent.Util.TraverseUtil)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player
local mouse = player:GetMouse()
local replicationRemote = CombatSystemsShared.TurretSystem.Events.Core.ReplicateState

-- FINALS
local cleaner = ConnectionCleaner.new()

-- STATE
local turretInfo: TurretFacade.TurretInfo?
local raycastParams: RaycastParams?
local rotationUtil: RotationUtil.SelfObject?
local traverseUtil: TraverseUtil.SelfObject?
local debugRayPart: Part?
local lastYawRotation = Vector3.new(math.huge, math.huge, math.huge)
local lastPitchRotation = Vector3.new(math.huge, math.huge, math.huge)
local timeAccumulator = 0.0
local turretLock = false

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(TurretViewEvents.TurretViewSet, funcs.handleTurretViewSet)
	scope.listen(TurretViewEvents.TurretViewCleared, funcs.handleTurretViewCleared)
	scope.listen(UserInputService.InputBegan, funcs.handleInput)
end

function module.destroy()
	cleaner:disconnectAll()
end

function module.getElevation(): number
	assert(turretInfo)
	local x, _y, _z = turretInfo.PitchMotor.C0:ToOrientation()
	return math.deg(x)
end

function module.isTurretLocked(): boolean
	return turretLock
end

-- INTERNAL FUNCTIONS
function funcs.handleTurretViewSet(newTurretInfo: TurretFacade.TurretInfo)
	raycastParams = TurretClientFacade.getCurrentRaycastParams()
	assert(raycastParams)

	turretInfo = newTurretInfo
	rotationUtil = RotationUtil.new(newTurretInfo)
	local yawBase = newTurretInfo.YawMotor.Part0
	traverseUtil = TraverseUtil.new(
		newTurretInfo,
		nil,
		nil,
		yawBase and yawBase:FindFirstChild("TraverseStart") :: Sound?,
		yawBase and yawBase:FindFirstChild("Traverse") :: Sound?,
		yawBase and yawBase:FindFirstChild("TraverseEnd") :: Sound?
	)

	cleaner:disconnectAll()
	cleaner:add(RunService.PreSimulation:Connect(function(deltaTime: number)
		funcs.updateTurretRotation(deltaTime)
	end))
	cleaner:add(RunService.Heartbeat:Once(function()
		CursorFacade.enableCursor()
	end))
end

function funcs.handleTurretViewCleared()
	cleaner:disconnectAll()

	if debugRayPart then
		debugRayPart:Destroy()
		debugRayPart = nil
	end
	if traverseUtil then
		traverseUtil:destroy()
		traverseUtil = nil
	end

	rotationUtil = nil
	turretInfo = nil
	raycastParams = nil
	lastYawRotation = Vector3.new(math.huge, math.huge, math.huge)
	lastPitchRotation = Vector3.new(math.huge, math.huge, math.huge)
	timeAccumulator = 0
	turretLock = false
end

function funcs.handleInput(inputObject: InputObject, gameProcessed: boolean)
	if gameProcessed then return end
	if not turretInfo then return end
	if inputObject.KeyCode ==TurretSystemConfig.KeyBindings.LockTurretKey then
		turretLock = not turretLock
	end
end

function funcs.updateTurretRotation(deltaTime: number)
	local rotation = rotationUtil
	local traverse = traverseUtil
	if not turretInfo or not raycastParams or not rotation or not traverse then return end
	if not turretInfo.TurretModel.Parent then return end
	if turretLock then return end

	local camera = workspace.CurrentCamera
	local inset: Vector2 = GuiService:GetGuiInset()
	local unitRay = camera:ViewportPointToRay(mouse.X, mouse.Y + inset.Y)
	local result = workspace:Raycast(unitRay.Origin, unitRay.Direction * 10000, raycastParams)
	local hit = result and result.Position or unitRay.Origin + (unitRay.Direction * 10000)
	rotation:rotateTurret(hit, deltaTime)

	traverse:update(deltaTime)

	local resolution = TurretSystemConfig.ReplicationResolution
	timeAccumulator = timeAccumulator + deltaTime
	if timeAccumulator >= resolution then
		local x0, y0, z0 = turretInfo.YawMotor.C0:ToOrientation()
		local yawRotation = Vector3.new(x0, y0, z0)
		local x1, y1, z1 = turretInfo.PitchMotor.C0:ToOrientation()
		local pitchRotation = Vector3.new(x1, y1, z1)
		local sensivity = 0.005
		if (yawRotation - lastYawRotation).Magnitude > sensivity or (pitchRotation - lastPitchRotation).Magnitude > sensivity then
			replicationRemote:FireServer(yawRotation, pitchRotation)
			lastYawRotation = yawRotation
			lastPitchRotation = pitchRotation
		end
		timeAccumulator -= resolution
	end

	if TurretSystemConfig.Debug then
		local pitchTarget = turretInfo.PitchMotor.Part1
		if pitchTarget then
			local origin = pitchTarget.Position
			local direction = pitchTarget.CFrame.LookVector * 10000
			result = workspace:Raycast(origin, direction, raycastParams)
			local hitPosition = result and result.Position or (origin + direction)
			funcs.renderDebugRay(origin, hitPosition)
		end
	end
end

function funcs.renderDebugRay(origin: Vector3, goal: Vector3)
	if not debugRayPart then debugRayPart = funcs.createDebugRayPart() end
	assert(debugRayPart)

	local rayDir = goal - origin
	local distance = rayDir.Magnitude
	if distance > 0.01 then
		local midPoint = origin + rayDir * 0.5
		debugRayPart.Size = Vector3.new(0.05, 0.05, distance)
		debugRayPart.CFrame = CFrame.lookAt(midPoint, goal)
		debugRayPart.Transparency = 0
	else
		debugRayPart.Transparency = 1
	end
end

function funcs.createDebugRayPart(): Part
	local debugPart = Instance.new("Part")
	debugPart.Name = "TurretDebugRay"
	debugPart.Anchored = true
	debugPart.CanCollide = false
	debugPart.CanQuery = false
	debugPart.CanTouch = false
	debugPart.CastShadow = false
	debugPart.Material = Enum.Material.Neon
	debugPart.Color = Color3.new(1, 0, 0)
	debugPart.Parent = workspace
	return debugPart
end

return module
