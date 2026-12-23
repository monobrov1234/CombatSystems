-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local JestGlobals = require(ReplicatedStorage.Packages.JestGlobals)

JestGlobals.jest.mock(ReplicatedStorage.CombatSystemsShared.VehicleSystem.VehicleFacade, function()
	return {}
end)

local ChassisRigService = require(ServerScriptService.CombatSystemsServer.VehicleSystem.Rig.Internal.Common.ChassisRigService)

-- TEST IMPORTS
local it = JestGlobals.it
local describe = JestGlobals.describe
local expect = JestGlobals.expect

-- TESTS
describe("ChassisRigService", function()
	it("creates an invisible non-collidable center of mass with configured density", function()
		local vehicleConfig = { PhysicalConfig = { Mass = 3 } } :: any

		local centerOfMass = ChassisRigService.createCenterOfMass(vehicleConfig, Vector3.new(2, 0, -1))

		expect(centerOfMass.CFrame).toEqual(CFrame.new(2, 0, -1))
		expect(centerOfMass.Name).toBe("CenterOfMass")
		expect(centerOfMass.Size).toEqual(Vector3.new(10, 10, 10))
		expect(centerOfMass.CanCollide).toBe(false)
		expect(centerOfMass.Transparency).toBe(1)
		assert(centerOfMass.CustomPhysicalProperties)
		expect(centerOfMass.CustomPhysicalProperties.Density).toBe(3)

		centerOfMass:Destroy()
	end)
end)
