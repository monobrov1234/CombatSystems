--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local GunSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local BackpackEvents = require(GunSystem.Platform.Events.BackpackEvents)
local GunClientFacade = require(GunSystem.Platform.GunClientFacade)
local GunFacade = require(CombatSystemsShared.GunSystem.GunFacade)
local GunSystemConfig = require(CombatSystemsShared.GunSystem.GunSystemConfig)

-- STATE
local gunInfo: GunFacade.GunInfo?
local baseFOV: number?
local zoomed = false
local zoomTween: Tween?

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(UserInputService.InputBegan, funcs.handleInputBegan)
	scope.listen(BackpackEvents.GunEquipped, funcs.handleGunEquipped)
	scope.listen(BackpackEvents.GunUnequipped, funcs.handleGunUnequipped)
end

function module.destroy()
	if gunInfo then funcs.handleGunUnequipped() end
end

function module.isZoomed()
	return zoomed
end

-- INTERNAL FUNCTIONS
function funcs.handleGunEquipped(newGunInfo: GunFacade.GunInfo)
	gunInfo = newGunInfo
	baseFOV = workspace.CurrentCamera.FieldOfView
end

function funcs.handleGunUnequipped()
	funcs.cancelZoomTween()
	if baseFOV then workspace.CurrentCamera.FieldOfView = baseFOV end
	zoomed = false
	gunInfo = nil
end

function funcs.handleInputBegan(input: InputObject, gameProcessed: boolean)
	if gameProcessed then return end
	if not gunInfo then return end

	if input.KeyCode == GunSystemConfig.KeyBindings.ZoomKey then
		local equipped: GunFacade.GunInfo? = GunClientFacade.getEquippedGun()
		if not equipped or equipped.Tool ~= gunInfo.Tool then return end

		local zoomConfig = gunInfo.Config.ZoomConfig
		if not zoomConfig.ZoomEnabled then return end

		funcs.toggleZoom()
	end
end

function funcs.tweenFOV(targetFOV: number, duration: number)
	funcs.cancelZoomTween()

	local camera = workspace.CurrentCamera
	local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	zoomTween = TweenService:Create(camera, tweenInfo, { FieldOfView = targetFOV })
	assert(zoomTween)
	zoomTween:Play()
end

function funcs.toggleZoom()
	assert(gunInfo and baseFOV)

	if zoomed then -- exit
		funcs.tweenFOV(baseFOV, gunInfo.Config.ZoomConfig.ZoomTweenDuration)
		zoomed = false
	else -- enter
		local zoomConfig = gunInfo.Config.ZoomConfig
		funcs.tweenFOV(baseFOV - zoomConfig.ZoomStrength, zoomConfig.ZoomTweenDuration)
		zoomed = true
	end
end

function funcs.cancelZoomTween()
	if zoomTween then
		zoomTween:Cancel()
		zoomTween = nil
	end
end

return module
