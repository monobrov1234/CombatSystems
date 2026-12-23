--!strict

local module = {}
local funcs = {}

-- IMPORTS
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local TurretSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local CharacterFacade = require(script.Parent.Parent.Parent.Parent.Platform.CharacterFacade)
local ConnectionCleaner = require(CombatSystemsShared.Utils.ConnectionCleaner)
local Logger = require(CombatSystemsShared.Utils.LoggerUtil)
local MunitionFacade = require(CombatSystemsShared.MunitionSystem.MunitionFacade)
local PredictProjectile = require(CombatSystemsShared.Libs.PredictProjectile)
local TurretClientFacade = require(TurretSystem.Platform.TurretClientFacade)
local TurretDropIndicatorEvents = require(TurretSystem.DropIndicator.Events.TurretDropIndicatorEvents)
local TurretFacade = require(CombatSystemsShared.TurretSystem.TurretFacade)
local TurretFireEvents = require(TurretSystem.Fire.Events.TurretFireEvents)
local TurretReloadEvents = require(TurretSystem.Reload.Events.TurretReloadEvents)
local TurretReloadFacade = require(TurretSystem.Reload.TurretReloadFacade)
local TurretRotationFacade = require(TurretSystem.Rotation.TurretRotationFacade)
local TurretSystemConfig = require(CombatSystemsShared.TurretSystem.TurretSystemConfig)
local TurretViewEvents = require(TurretSystem.Platform.Events.TurretViewEvents)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer
local mouse = player:GetMouse()
local reloadBarClone: GuiObject?
local distanceBarClone: GuiObject?

-- FINALS
local _log: Logger.SelfObject = Logger.new("TurretGuiController")
local cleaner = ConnectionCleaner.new()

-- STATE
local turretHudGui: typeof(game:GetService("StarterGui").CombatSystemsGui.TurretSystemGui.TurretHud)
local cursorHudGui: typeof(game:GetService("StarterGui").CombatSystemsGui.TurretSystemGui.TurretCursorHud)
local reloadBarYOffset = 40
local turretInfo: TurretFacade.TurretInfo?
local turretState: TurretFacade.TurretStateInfo?

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	CharacterFacade.observe(scope, funcs.handleCharacterAdded)
end

-- INTERNAL FUNCTIONS
function funcs.handleCharacterAdded(_character: Model, scope: ApplicationService.Scope)
	local playerGui = player:WaitForChild("PlayerGui")
	local turretSystemGui = playerGui:WaitForChild("CombatSystemsGui"):WaitForChild("TurretSystemGui")
	turretHudGui = turretSystemGui:WaitForChild("TurretHud") :: typeof(turretHudGui)
	cursorHudGui = turretSystemGui:WaitForChild("TurretCursorHud") :: typeof(cursorHudGui)
	scope.add(function() cleaner:disconnectAll() end)

	-- SUBSCRIPTIONS
	scope.listen(TurretViewEvents.TurretViewSet, funcs.handleTurretViewSet)
	scope.listen(TurretViewEvents.TurretViewCleared, funcs.handleTurretViewCleared)
	scope.listen(TurretViewEvents.TurretStateChanged, funcs.handleTurretStateChanged)
	scope.listen(TurretFireEvents.TurretFired, funcs.handleTurretFire)
	scope.listen(TurretReloadEvents.ReloadStarted, funcs.handleReloadStarted)
	scope.listen(TurretDropIndicatorEvents.DropCalculationRequested, funcs.handleDropCalculationRequested)
	scope.listen(TurretDropIndicatorEvents.DropIndicatorRequested, funcs.handleDropIndicatorRequested)
	scope.listen(TurretDropIndicatorEvents.DropIndicatorHideRequested, funcs.handleDropIndicatorHideRequested)
end

function funcs.handleTurretViewSet(newTurretInfo: TurretFacade.TurretInfo)
	turretInfo = newTurretInfo

	turretHudGui.Enabled = true
	cursorHudGui.Cursor.Visible = false
	cursorHudGui.DropIndicator.Visible = false
	cursorHudGui.DistanceBar.Visible = false
	cursorHudGui.Enabled = true

	cleaner:add(RunService.Heartbeat:Connect(funcs.handleUpdateCursor))
	cleaner:add(RunService.Heartbeat:Connect(funcs.handleUpdateCursorHud))

	if turretState then
		funcs.rebuildHotbar()
	end
end

function funcs.handleTurretViewCleared()
	cleaner:disconnectAll()

	funcs.hideDropIndicator()
	turretHudGui.Enabled = false
	cursorHudGui.Enabled = false
	if reloadBarClone then
		reloadBarClone:Destroy()
		reloadBarClone = nil
	end
	if distanceBarClone then
		distanceBarClone:Destroy()
		distanceBarClone = nil
	end

	turretInfo = nil
end

function funcs.handleTurretStateChanged(newTurretState: TurretFacade.TurretStateInfo?)
	if newTurretState then -- keep old value if the state is erased
		turretState = newTurretState
	end

	if turretInfo then
		funcs.rebuildHotbar()
	end
end

function funcs.handleReloadStarted(duration: number)
	funcs.startReload(duration)
end

function funcs.handleDropCalculationRequested(calcDuration: number, stayDuration: number, munitionName: string)
	funcs.calculateDrop(calcDuration, stayDuration, munitionName)
end

function funcs.handleDropIndicatorRequested(munitionName: string)
	funcs.updateDropIndicator(munitionName)
end

function funcs.handleDropIndicatorHideRequested()
	funcs.hideDropIndicator()
end

function funcs.handleTurretFire()
end

function funcs.handleUpdateCursorHud()
	assert(turretInfo)
	local centerHud = turretHudGui:FindFirstChild("CenterHud") :: any
	assert(centerHud)

	centerHud.LockIndicator.Visible = TurretRotationFacade.isTurretLocked()

	if turretState then
		local maxClipSize = turretState.UsingMainGun and turretInfo.TurretConfig.GunConfig.ClipSize or turretInfo.TurretConfig.GunConfig.CoaxConfig.ClipSize
		centerHud.ClipSize.Text = "Clip: " .. tostring(TurretClientFacade.getCurrentClipSize()) .. "/" .. tostring(maxClipSize)
		centerHud.CoaxIndicator.Visible = not turretState.UsingMainGun
	end

	if TurretReloadFacade.isReloading() or TurretReloadFacade.isReloadingCoax() then
		local reloadEndTime = TurretReloadFacade.getReloadEndTime()
		local remaining = reloadEndTime - os.clock()
		centerHud.ReloadTimer.Text = string.format("%.1f", remaining):gsub("%.", ",")
	else
		centerHud.ReloadTimer.Text = "0,0"
	end

	if TurretReloadFacade.isReloading() then
		centerHud.StatusIndicator.Text = "MAIN GUN RELOADING..."
		centerHud.StatusIndicator.Visible = true
	elseif TurretReloadFacade.isReloadingCoax() then
		centerHud.StatusIndicator.Text = "COAX GUN RELOADING..."
		centerHud.StatusIndicator.Visible = true
	else
		centerHud.StatusIndicator.Visible = false
	end

	centerHud.ElevationIndicator.Text = "ELEV: " .. tostring(math.round(TurretRotationFacade.getElevation())) .. "°"
end

function funcs.rebuildHotbar()
	assert(turretInfo and turretState)
	local hotbar = turretHudGui:FindFirstChild("Hotbar") :: Frame
	assert(hotbar)
	local template = hotbar:FindFirstChild("HotbarTemplateItem") :: Frame
	assert(template)

	for _, child: Instance in ipairs(hotbar:GetChildren()) do
		if child.Name ~= "HotbarTemplateItem" and child:IsA("Frame") then
			child:Destroy()
		end
	end

	local function initMunitionItem(item: Instance, name: string, icon: number?)
		local config: MunitionFacade.DefaultType = MunitionFacade.getConfig(name)
		assert(config, "Munition doesn't have config (should not happen)")

		item.Name = name
		local itemGui = item :: any
		itemGui.Title.Text = config.DisplayName or name

		if icon then
			itemGui.Icon.Image = "rbxassetid://" .. tostring(icon)
		else
		end

		itemGui.Visible = true
		itemGui.Parent = hotbar
	end

	if turretState.UsingMainGun then
		for i: number, munition in ipairs(turretInfo.TurretConfig.GunConfig.AmmoTypes) do
			local item = template:Clone()
			initMunitionItem(item, munition.name, munition.iconId)
			item.LayoutOrder = i
		end
	else
		local item = template:Clone()
		local coaxConfig = turretInfo.TurretConfig.GunConfig.CoaxConfig
		initMunitionItem(item, coaxConfig.AmmoType, coaxConfig.AmmoIconId)
	end

	funcs.updateHotbar()
end

function funcs.updateHotbar()
	assert(turretInfo and turretState)
	local hotbar = turretHudGui:FindFirstChild("Hotbar") :: Frame
	assert(hotbar)
	local template = hotbar:FindFirstChild("HotbarTemplateItem") :: Frame
	assert(template)

	if turretState.UsingMainGun then
		for _, item: Instance in ipairs(hotbar:GetChildren()) do
			local found = false
			for _, munition in ipairs(turretInfo.TurretConfig.GunConfig.AmmoTypes) do
				if item.Name == munition.name then
					found = true
					break
				end
			end

			if not found then continue end

			local itemGui = item :: any
			itemGui.Count.Text = tostring(turretState.MunitionStorage[itemGui.Name])
			itemGui.Icon.SelectedOutline.Transparency = (turretState.SelectedMunition == itemGui.Name) and 0 or 1
		end
	else
		for _, item: Instance in ipairs(hotbar:GetChildren()) do
			if item.Name == turretInfo.TurretConfig.GunConfig.CoaxConfig.AmmoType then
				local itemGui = item :: any
				itemGui.Count.Text = tostring(turretState.CoaxAmmoSize)
				itemGui.Icon.SelectedOutline.Transparency = 0
			end
		end
	end
end

function funcs.startReload(duration: number)
	local barClone = cursorHudGui.ReloadBar:Clone()
	reloadBarClone = barClone
	local inset = GuiService:GetGuiInset()
	barClone.Position = UDim2.new(0, mouse.X + inset.X, 0, mouse.Y + inset.Y + reloadBarYOffset)
	barClone.Parent = cursorHudGui

	local startTime = os.clock()
	local connection: RBXScriptConnection
	connection = cleaner:add(RunService.PreSimulation:Connect(function()
		local progress = math.clamp((os.clock() - startTime) / duration, 0, 1)
		if progress < 1 then
			barClone.Position = UDim2.new(0, mouse.X + inset.X, 0, mouse.Y + inset.Y + reloadBarYOffset)
			barClone.ReloadProgress.Size = UDim2.new(progress, 0, 1, 0)
			barClone.ReloadProgress.Visible = true
			barClone.Visible = true
		else
			barClone:Destroy()
			if reloadBarClone == barClone then reloadBarClone = nil end
			cleaner:disconnect(connection)
		end
	end)) :: RBXScriptConnection
end

function funcs.handleUpdateCursor()
	local turretState = TurretClientFacade.getCurrentTurretState()
	if not turretState then return end
	assert(turretInfo)

	local selectedMunition: string? = TurretClientFacade.getCurrentSelectedMunition()
	assert(selectedMunition)
	local config: MunitionFacade.DefaultType? = MunitionFacade.getConfig(selectedMunition)
	assert(config)

	local firingPoint: BasePart? = turretState.UsingMainGun and turretInfo.FiringPoint or turretInfo.FiringPointCoax
	if not firingPoint then
		cursorHudGui.Cursor.Visible = false
		return
	end

	local raycastParams = TurretClientFacade.getCurrentRaycastParams()
	assert(raycastParams)

	local origin: Vector3 = firingPoint.Position
	local direction: Vector3 = firingPoint.CFrame.LookVector * config.MaxDistance
	local result: RaycastResult<BasePart>? = workspace:Raycast(origin, direction, raycastParams)

	local hitPosition: Vector3 = result and result.Position or (origin + direction)
	local camera = workspace.CurrentCamera
	local viewportPoint, onScreen = camera:WorldToViewportPoint(hitPosition)
	if onScreen then
		local vpSize = camera.ViewportSize
		cursorHudGui.Cursor.Position = UDim2.new(viewportPoint.X / vpSize.X, 0, viewportPoint.Y / vpSize.Y, 0)
		cursorHudGui.Cursor.Visible = true
	else
		cursorHudGui.Cursor.Visible = false
	end
end

function funcs.updateDropIndicator(munitionName: string)
	assert(turretInfo)
	local config: MunitionFacade.DefaultType? = MunitionFacade.getConfig(munitionName)
	assert(config)

	local firingPoint: BasePart = turretInfo.FiringPoint
	local origin: Vector3 = firingPoint.Position
	local direction: Vector3 = firingPoint.CFrame.LookVector

	local rayParams: RaycastParams? = TurretClientFacade.getCurrentRaycastParams()
	assert(rayParams)
	local rayResult = PredictProjectile:ComputeProjectileRaycastHit(
		origin,
		direction * config.BallisticConfig.Speed,
		config.BallisticConfig.Gravity,
		TurretSystemConfig.DropIndicatorConfig.Resolution,
		TurretSystemConfig.DropIndicatorConfig.Steps,
		rayParams)

	local hitPosition: Vector3 = rayResult and rayResult.Position or (origin + (direction * config.MaxDistance))
	local camera = workspace.CurrentCamera
	local viewportPoint: Vector3, onScreen: boolean = camera:WorldToViewportPoint(hitPosition)
	if onScreen then
		local vpSize: Vector2 = camera.ViewportSize
		cursorHudGui.DropIndicator.Position = UDim2.new(viewportPoint.X / vpSize.X, 0, viewportPoint.Y / vpSize.Y, 0)
		cursorHudGui.DropIndicator.Visible = true
	else
		funcs.hideDropIndicator()
	end
end

function funcs.calculateDrop(calcDuration: number, stayDuration: number, munitionName: string)
	if not turretInfo then return end
	local barClone = cursorHudGui.DistanceBar:Clone()
	distanceBarClone = barClone
	barClone.Parent = cursorHudGui

	local startTime = os.clock()
	local connection: RBXScriptConnection
	connection = cleaner:add(RunService.PreRender:Connect(function()
		if not turretInfo then
			barClone:Destroy()
			if distanceBarClone == barClone then
				distanceBarClone = nil
			end
			cleaner:disconnect(connection)
			return
		end

		local progress = math.clamp((os.clock() - startTime) / calcDuration, 0, 1)
		if progress < 1 then
			barClone.ProgressBar.Size = UDim2.new(progress, 0, 1, 0)
			barClone.ProgressBar.Visible = true
			barClone.Visible = true
		else
			barClone:Destroy()
			if distanceBarClone == barClone then distanceBarClone = nil end
			funcs.updateDropIndicator(munitionName)
			cleaner:add(task.delay(stayDuration, funcs.hideDropIndicator))
			cleaner:disconnect(connection)
		end
	end)) :: RBXScriptConnection
end

function funcs.hideDropIndicator()
	cursorHudGui.DropIndicator.Visible = false
end

return module
