--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local CharacterFacade = require(script.Parent.Parent.Parent.Parent.Platform.CharacterFacade)
local CameraShakeInstance = require(CombatSystemsShared.Libs.CameraShaker.CameraShakeInstance)
local CameraShaker = require(CombatSystemsShared.Libs.CameraShaker)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player

-- TYPES
type Shaker = {
	Start: (Shaker) -> (),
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

-- PUBLIC API
function module.init()
	-- SUBSCRIPTIONS
	CharacterFacade.onSpawn(funcs.handleCharacterAdded, function()
		camShake:Start()
	end)
end

function module.drawTense(distance: number, maxDistance: number, tenseStay: number, transparencyMultiplier: number, timeMultiplier: number)
	if distance > maxDistance then return end
	local linear = 1 - distance / maxDistance
	local interpolation = linear ^ 2
	local vign: ImageLabel = suppressionHud.Tense.TenseImage:Clone()
	vign.Parent = suppressionHud.Tense
	vign.ImageTransparency = (1 - linear / 1.5) * transparencyMultiplier
	task.delay(tenseStay, function()
		local info = TweenInfo.new(interpolation * timeMultiplier, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
		local tw = TweenService:Create(vign, info, { ImageTransparency = 1 })
		tw.Completed:Connect(function()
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
function funcs.handleCharacterAdded(_character: Model)
	local playerGui = player.PlayerGui
	suppressionHud = playerGui:WaitForChild("CombatSystemsGui"):WaitForChild("MunitionSystemGui"):WaitForChild("SuppressionOverlay") :: typeof(suppressionHud)
end

return module
