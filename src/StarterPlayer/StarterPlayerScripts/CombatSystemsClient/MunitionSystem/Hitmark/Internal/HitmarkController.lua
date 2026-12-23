--!strict

local module = {}
local funcs = {}

-- IMPORTS
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local CombatSystemsShared = ReplicatedStorage.CombatSystemsShared
local MunitionSystem = script.Parent.Parent.Parent
local ApplicationService = require(CombatSystemsShared.ApplicationService)
local CharacterFacade = require(script.Parent.Parent.Parent.Parent.Platform.CharacterFacade)
local DamageFacade = require(CombatSystemsShared.MunitionSystem.Damage.DamageFacade)
local MunitionClientFacade = require(MunitionSystem.Platform.MunitionClientFacade)
local MunitionEvents = require(MunitionSystem.Platform.Events.MunitionEvents)
local MunitionRayHitInfo = require(CombatSystemsShared.MunitionSystem.Types.MunitionRayHitInfo)

-- ROBLOX OBJECTS
local player = Players.LocalPlayer :: Player
local mouse = player:GetMouse()
local explosionHitmark: RemoteEvent = CombatSystemsShared.MunitionSystem.Events.ClientFX.ServerToClient.ExplosionHitmark

-- STATE
local hitmarkGui: typeof(game:GetService("StarterGui").CombatSystemsGui.MunitionSystemGui.Hitmark)
local damageContainer: typeof(game:GetService("StarterGui").CombatSystemsGui.MunitionSystemGui.Hitmark.DamageContainer)
local lifetime: ApplicationService.Scope
local dObjectTweenInfo = TweenInfo.new(1.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local humanoidTweenInfo = TweenInfo.new(0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local endSize = UDim2.new(0, 60, 0, 20)
local endTransparency = 0.7
local startXMargin = 10
local startYMargin = -10
local endXMargin = 40
local endYMargin = -35
local xMarginRandomness = 10
local yMarginRandomness = 10

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	CharacterFacade.observe(scope, funcs.handleCharacterAdded)
end

-- INTERNAL FUNCTIONS
function funcs.handleCharacterAdded(_character: Model, scope: ApplicationService.Scope)
	lifetime = scope

	local playerGui = player:WaitForChild("PlayerGui")
	hitmarkGui = playerGui:WaitForChild("CombatSystemsGui"):WaitForChild("MunitionSystemGui"):WaitForChild("Hitmark") :: typeof(hitmarkGui)
	damageContainer = hitmarkGui:WaitForChild("DamageContainer") :: typeof(damageContainer)

	-- SUBSCRIPTIONS
	scope.listen(mouse.Move, funcs.handleMouseMove)
	scope.listen(MunitionEvents.RayEnded, funcs.handleRayEnded)
	scope.listen(explosionHitmark.OnClientEvent, funcs.handleExplosionHitmark)
end

function funcs.tween(object: Instance, goal, tt: number?, es: Enum.EasingStyle, ed: Enum.EasingDirection)
	return TweenService:Create(object, TweenInfo.new(tt or 0, es, ed, 0, false, 0), goal)
end

function funcs.handleRayEnded(ray: MunitionClientFacade.RayInfo, hit: MunitionRayHitInfo.Common)
	if player ~= ray.Player then return end
	if not hit.Hit then return end
	local fullHit = hit :: MunitionRayHitInfo.CommonFull

	if not DamageFacade.canDamageHit(player, player.Team, fullHit, ray.MunitionConfig) then return end
	local damage = DamageFacade.calculateDirectDamage(ray.Body, fullHit, ray.MunitionConfig)

	local character: Model? = hit.Hit:FindFirstAncestorOfClass("Model")
	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			funcs.showHitmark(damage, Color3.new(1, 0.235294, 0), humanoidTweenInfo)
			return
		end
	end

	funcs.showHitmark(damage, Color3.new(0, 0.615686, 1), dObjectTweenInfo)
end

function funcs.handleExplosionHitmark(totalDamage: number, armored: boolean)
	local color = armored and Color3.fromRGB(21, 0, 255) or Color3.fromRGB(255, 32, 32)
	local box = damageContainer.Box:Clone()
	box.UIStroke.Color = color
	box.Visible = true
	box.Parent = damageContainer

	funcs.tween(box, { Size = UDim2.new(0, 80, 0, 80) }, 0.25, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out):Play()
	funcs.tween(box.UIStroke, { Transparency = 1 }, 0.25, Enum.EasingStyle.Linear, Enum.EasingDirection.Out):Play()
	Debris:AddItem(box, 0.5)

	funcs.showHitmark(totalDamage, color, armored and dObjectTweenInfo or humanoidTweenInfo)
end

function funcs.showHitmark(damage: number, color: Color3, tweenInfo: TweenInfo)
	if not hitmarkGui or not hitmarkGui.Parent then return end
	if damage == 0 then return end
	damage = math.round(damage * 100) / 100 -- round to 2 decimal places

	local damageClone = damageContainer.Damage:Clone()
	damageClone.Text.Text = tostring(damage)
	damageClone.Text.TextColor3 = color
	damageClone.Visible = true
	damageClone.Parent = damageContainer

	local randStartX = math.random(-xMarginRandomness, xMarginRandomness)
	local randStartY = math.random(-yMarginRandomness, yMarginRandomness)
	local randEndX = math.random(-xMarginRandomness, xMarginRandomness)
	local randEndY = math.random(-yMarginRandomness, yMarginRandomness)

	local startPos = UDim2.new(0.5, startXMargin + randStartX, 0.5, startYMargin + randStartY)
	damageClone.Position = startPos
	local endPos = UDim2.new(0.5, endXMargin + randEndX, 0.5, endYMargin + randEndY)
	local tween = TweenService:Create(damageClone, tweenInfo, {
		Position = endPos,
	})

	local transparencyTween = TweenService:Create(damageClone.Text, tweenInfo, {
		TextTransparency = endTransparency,
		Size = endSize,
	})

	tween:Play()
	transparencyTween:Play()

	lifetime.delay(tweenInfo.Time, function()
		if damageClone then damageClone:Destroy() end
	end)
end

function funcs.handleMouseMove()
	if not hitmarkGui or not hitmarkGui.Parent then return end
	local inset = GuiService:GetGuiInset()
	damageContainer.Position = UDim2.new(0, mouse.X + inset.X, 0, mouse.Y + inset.Y)
end

return module
