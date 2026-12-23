--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ServerScriptService = game:GetService("ServerScriptService")
local RigUtil = require(ServerScriptService.CombatSystemsServer.Platform.RigUtil)

-- IMPORTS INTERNAL
local Common = script.Parent.Parent.Parent.Common
local WheelRigService = require(Common.WheelRigService)

-- PUBLIC API
function module.collectWheels(vehicle: Model, container: Instance): { BasePart }
	local wheels = WheelRigService.findWheels(vehicle)
	for _, wheel in wheels do
		assert(wheel:IsDescendantOf(container), wheel:GetFullName() .. " is outside Tracks")
		local side = wheel:GetAttribute("TrackSide")
		assert(side == "L" or side == "R", "Invalid TrackSide on " .. wheel:GetFullName())
	end
	return wheels
end

function module.createBallColliders(wheels: { BasePart })
	for _, wheel in wheels do
		for _, part in wheel:GetDescendants() do
			if part:IsA("BasePart") then part.CanCollide = false end
		end
		if wheel.CanCollide then funcs.addBallCollider(wheel) end
	end
end

-- INTERNAL FUNCTIONS
function funcs.addBallCollider(wheel: BasePart)
	if wheel:IsA("Part") and wheel.Shape == Enum.PartType.Ball then return end
	local ball = Instance.new("Part")
	ball.Name = "WheelCollider"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * wheel.Size.Y
	ball.CFrame = wheel.CFrame
	ball.Massless = true
	ball.Transparency = 1
	ball.CollisionGroup = "Wheel"
	ball.CustomPhysicalProperties = wheel.CustomPhysicalProperties
	ball.Parent = wheel
	RigUtil.weld(ball, wheel)
	wheel.CanCollide = false
end

return module
