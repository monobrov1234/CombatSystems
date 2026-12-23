--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MunitionSystem = script.Parent.Parent.Parent
local ApplicationService = require(ReplicatedStorage.CombatSystemsShared.ApplicationService)
local MunitionClientFacade = require(MunitionSystem.Platform.MunitionClientFacade)
local MunitionEvents = require(MunitionSystem.Platform.Events.MunitionEvents)

-- STATE
local muzzleFlashRays = {} :: { [BasePart]: boolean }

-- PUBLIC API
function module.init(scope: ApplicationService.Scope)
	-- SUBSCRIPTIONS
	scope.listen(MunitionEvents.RayFired, function(ray: MunitionClientFacade.RayInfo)
		if not ray.Origin then return end

		local origin = ray.Origin
		local handler = ray.MunitionConfig.FXConfig.ShootFXHandler
		if not handler or handler.HandlerModuleName ~= script.Name then return end

		for _, v: Instance in pairs(origin:GetDescendants()) do
			if not v:IsA("ParticleEmitter") then continue end

			local amount = 1
			local amountValue = v:FindFirstChild("Amount") or v:FindFirstChild("EmitSize")
			if amountValue and (amountValue:IsA("NumberValue") or amountValue:IsA("IntValue")) then
				amount = (amountValue :: NumberValue | IntValue).Value
			end

			v:Emit(amount)
		end

		if muzzleFlashRays[origin] then return end
		local light = origin:FindFirstChild("Light")
		if not light or not light:IsA("Light") then return end

		local flash = scope.child(light)
		muzzleFlashRays[origin] = true
		light.Enabled = true
		flash.add(function()
			light.Enabled = false
			muzzleFlashRays[origin] = nil
		end)
		flash.delay(0.1, flash.destroy)
	end)
end

return module
