--!strict

local module = {}
local funcs = {}

-- IMPORTS
local ServerScriptService = game:GetService("ServerScriptService")
local RigUtil = require(ServerScriptService.CombatSystemsServer.Platform.RigUtil)

-- IMPORTS INTERNAL
local SuspensionRigService = require(script.Parent.SuspensionRigService)

-- PUBLIC API
function module.findWheels(vehicle: Model): { BasePart }
	local wheels: { BasePart } = {}
	for _, part in vehicle:GetDescendants() do
		if part:IsA("BasePart") and part:HasTag("Wheel") then
			table.insert(wheels, part)
		end
	end
	return wheels
end

function module.collectMounts(chassis: BasePart, wheels: { BasePart }): { SuspensionRigService.WheelMount }
	local mounts: { SuspensionRigService.WheelMount } = {}
	for i, wheel in wheels do
		mounts[i] = {
			Position = chassis.CFrame:PointToObjectSpace(wheel.Position),
			Radius = wheel.Size.Y / 2,
		}
	end
	return mounts
end

function module.prepareWheels(container: Instance, wheels: { BasePart }, properties: PhysicalProperties): number
	RigUtil.clearWelds(container)
	local mass = 0
	for _, wheel in wheels do
		funcs.prepareWheel(wheel, properties)
		mass += wheel.Mass
	end
	return mass
end

function module.attachWheels(chassis: BasePart, wheels: { BasePart }, springs: { SuspensionRigService.SpringSettings }, totalForce: number): { Attachment }
	local attachments: { Attachment } = {}
	local force = totalForce / #wheels
	for i, wheel in wheels do
		attachments[i] = funcs.attachWheel(chassis, wheel, springs[i], force * wheel.Size.Y / 2)
	end
	return attachments
end

-- INTERNAL FUNCTIONS
function funcs.prepareWheel(wheel: BasePart, properties: PhysicalProperties)
	wheel.CollisionGroup = "Wheel"
	wheel.CustomPhysicalProperties = properties
	wheel.Massless = false
	for _, part in wheel:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = "Wheel"
			part.Massless = true
			RigUtil.weld(part, wheel)
		end
	end
end

function funcs.attachWheel(chassis: BasePart, wheel: BasePart, settings: SuspensionRigService.SpringSettings, torque: number): Attachment
	local mount = Instance.new("Attachment")
	mount.CFrame = CFrame.new(settings.Position) * CFrame.Angles(0, 0, -math.pi / 2)
	mount.Parent = chassis

	local hub = Instance.new("Attachment")
	hub.Parent = wheel

	local spring = Instance.new("SpringConstraint")
	spring.Name = "SuspensionSpring"
	spring.Attachment0 = mount
	spring.Attachment1 = hub
	spring.FreeLength = settings.FreeLength
	spring.Stiffness = settings.Stiffness
	spring.Damping = settings.Damping
	spring.MaxForce = settings.MaxForce
	spring.Parent = wheel

	local motor = Instance.new("CylindricalConstraint")
	motor.Name = "WheelMotor"
	motor.Attachment0 = mount
	motor.Attachment1 = hub
	motor.InclinationAngle = 90
	motor.AngularActuatorType = Enum.ActuatorType.Motor
	motor.MotorMaxTorque = torque
	motor.UpperLimit = settings.UpperLimit
	motor.LowerLimit = settings.LowerLimit
	motor.LimitsEnabled = true
	motor.Parent = wheel
	return mount
end

return module
