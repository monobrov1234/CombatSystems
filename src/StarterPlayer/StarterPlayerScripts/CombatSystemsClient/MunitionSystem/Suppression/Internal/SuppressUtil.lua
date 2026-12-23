--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local CharacterFacade = require(script.Parent.Parent.Parent.Parent.Platform.CharacterFacade)
local CameraShakeInstance = require(CombatSystemsShared.Libs.CameraShaker.CameraShakeInstance)
local CameraShaker = require(CombatSystemsShared.Libs.CameraShaker)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player

-- TYPES
type Shaker = {
	Start: (Shaker) -> (),
	Stop: (Shaker) -> (),
	Shake: (Shaker, unknown) -> (),
}

export type ShakeConfig = {
	MagnitudeMult: number,
	Roughness: number,
	FadeInTime: number,
	FadeOutTime: number,
	PosInfluence: Vector3,
	RotInfluence: Vector3,
}

-- FINALS
local camShake = (CameraShaker.new(Enum.RenderPriority.Camera.Value, function(shakeCf: CFrame)
	local camera = workspace.CurrentCamera
	if camera then camera.CFrame = camera.CFrame * shakeCf end
end) :: unknown) :: Shaker

-- STATE
local suppressionHud: typeof(game:GetService("StarterGui").CombatSystemsGui.MunitionSystemGui.SuppressionOverlay)
local lifetime: ApplicationService.Scope

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	CharacterFacade.observe(scope, funcs.handleCharacterAdded)
end

function module.drawTense(distance: number, maxDistance: number, tenseStay: number, transparencyMultiplier: number, timeMultiplier: number)
	if distance > maxDistance then return end
	local linear = 1 - distance / maxDistance
	local interpolation = linear ^ 2
	local vign: ImageLabel = suppressionHud.Tense.TenseImage:Clone()
	vign.Parent = suppressionHud.Tense
	vign.ImageTransparency = (1 - linear / 1.5) * transparencyMultiplier
	local effect = lifetime.own(vign)
	effect.delay(tenseStay, function()
		local tw = funcs.tween(vign, { ImageTransparency = 1 }, interpolation * timeMultiplier, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
		effect.listen(tw.Completed, function()
			vign:Destroy()
		end)
		tw:Play()
	end)
end

function module.shakeCamera(distance: number, maxDistance: number, shakeConfig: ShakeConfig)
	if distance > maxDistance then return end
	local linear = 1 - distance / maxDistance
	local interpolation = linear ^ 2
	local c = CameraShakeInstance.new(
		interpolation * shakeConfig.MagnitudeMult,
		shakeConfig.Roughness,
		shakeConfig.FadeInTime,
		shakeConfig.FadeOutTime * (1 + interpolation)
	)
	c.PositionInfluence = shakeConfig.PosInfluence
	c.RotationInfluence = shakeConfig.RotInfluence
	camShake:Shake(c)
end

-- INTERNAL FUNCTIONS
function funcs.handleCharacterAdded(_character: Model, scope: ApplicationService.Scope)
	lifetime = scope

	local playerGui = player:WaitForChild("PlayerGui")
	suppressionHud = playerGui:WaitForChild("CombatSystemsGui"):WaitForChild("MunitionSystemGui"):WaitForChild("SuppressionOverlay") :: typeof(suppressionHud)
	camShake:Start()
	scope.add(function() camShake:Stop() end)
end

function funcs.tween(
	object: Instance,
	propertyTable: { [string]: any },
	tweenTime: number,
	easingStyle: Enum.EasingStyle,
	easingDirection: Enum.EasingDirection
)
	return game:GetService("TweenService"):Create(object, TweenInfo.new(tweenTime, easingStyle, easingDirection, 0, false, 0), propertyTable)
end

return module
