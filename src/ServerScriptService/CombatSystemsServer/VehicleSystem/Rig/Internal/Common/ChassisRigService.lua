--!strict

local module = {}

-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RigUtil = require(ServerScriptService.CombatSystemsServer.Platform.RigUtil)
local VehicleFacade = require(ReplicatedStorage.CombatSystemsShared.VehicleSystem.VehicleFacade)

-- PUBLIC API
function module.getChassisMass(config: VehicleFacade.DefaultType): number
	return config.PhysicalConfig.Mass * 1000
end

function module.createCenterOfMass(config: VehicleFacade.DefaultType, offset: Vector3): Part
	local ballast = Instance.new("Part")
	ballast.Name = "CenterOfMass"
	ballast.Size = Vector3.new(10, 10, 10)
	ballast.CFrame = CFrame.new(offset)
	ballast.CanCollide = false
	ballast.Transparency = 1
	ballast.CustomPhysicalProperties = PhysicalProperties.new(config.PhysicalConfig.Mass, 0, 0, 0, 0)
	return ballast
end

function module.rigChassis(vehicle: Model, chassis: BasePart, config: VehicleFacade.DefaultType, offset: Vector3, excluded: Instance): number
	assert(not vehicle:FindFirstChild("CenterOfMass"), vehicle.Name .. " is already rigged")
	local ballast = module.createCenterOfMass(config, offset)
	ballast.CFrame = chassis.CFrame * ballast.CFrame

	chassis.RootPriority = 127
	for _, part in vehicle:GetDescendants() do
		if not part:IsA("BasePart") or part:IsDescendantOf(excluded) then continue end
		part.CollisionGroup = "Vehicle"
		part.CustomPhysicalProperties = config.PhysicalConfig.DefaultPhysicalProperties
		part.Massless = true
		if part == chassis or part:FindFirstChildOfClass("Weld") or part:FindFirstChildOfClass("WeldConstraint") then continue end
		RigUtil.weld(part, chassis)
	end

	ballast.Parent = vehicle
	RigUtil.weld(ballast, chassis)
	return ballast.Mass
end

return module
