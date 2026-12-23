--!strict

local module = {}

-- IMPORTS
local MunitionSystem = script.Parent.Parent.Parent
local MunitionClientFacade = require(MunitionSystem.Platform.MunitionClientFacade)
local MunitionEvents = require(MunitionSystem.Platform.Events.MunitionEvents)

-- STATE
local muzzleFlashRays = {} :: { [BasePart]: boolean }

-- PUBLIC API
function module.init()
	-- SUBSCRIPTIONS
	MunitionEvents.RayFired:connect(function(ray: MunitionClientFacade.RayInfo)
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
		muzzleFlashRays[origin] = true

		local light = origin:FindFirstChild("Light") :: Light?
		if light then
			light.Enabled = true
			task.delay(0.1, function()
				if light then light.Enabled = false end
				muzzleFlashRays[origin] = nil
			end)
		end
	end)
end

return module
