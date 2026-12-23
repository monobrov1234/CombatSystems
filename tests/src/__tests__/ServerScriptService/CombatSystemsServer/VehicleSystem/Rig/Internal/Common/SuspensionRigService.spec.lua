-- IMPORTS
local JestGlobals = require(game:GetService("ReplicatedStorage").Packages.JestGlobals)
local ServerScriptService = game:GetService("ServerScriptService")
local SuspensionRigService = require(ServerScriptService.CombatSystemsServer.VehicleSystem.Rig.Internal.Common.SuspensionRigService)

-- TEST IMPORTS
local describe = JestGlobals.describe
local it = JestGlobals.it
local expect = JestGlobals.expect

-- INTERNAL FUNCTIONS
local function calculateSuspension(mode)
	local mounts = {
		{ Position = Vector3.new(-2, 0, -4), Radius = 1 },
		{ Position = Vector3.new(4, 1, -3), Radius = 1 },
		{ Position = Vector3.new(-2, 0, 4), Radius = 2 },
		{ Position = Vector3.new(4, 1, 5), Radius = 2 },
	}
	return SuspensionRigService.calculateSuspension({
		RideHeight = 1,
		StaticSag = 2,
		CompressionTravel = 0.8,
		ExtensionTravel = 2.5,
		DampingRatio = 0.5,
		MaxForce = math.huge,
		BalanceMode = mode,
		NormalizeMounts = true,
	}, mounts, 400, 200)
end

-- TESTS
describe("SuspensionRigService", function()
	it("centers the ballast and aligns contact heights for mixed wheel sizes", function()
		local center, springs = calculateSuspension("Center")
		expect(center).toEqual(Vector3.new(1, 0, 0.5))
		expect(springs[1].Position.Y).toBe(0)
		expect(springs[2].Position.Y).toBe(0)
		expect(springs[3].Position.Y).toBe(1)
		expect(springs[4].Position.Y).toBe(1)
	end)

	it("supports the chassis weight without a net pitch or roll moment", function()
		local center, springs = calculateSuspension("Preload")
		expect(center).toEqual(Vector3.zero)
		local force, x, z = 0, 0, 0
		for _, spring in springs do
			local load = spring.Stiffness * (spring.FreeLength - 1)
			force += load
			x += spring.Position.X * load
			z += spring.Position.Z * load
		end
		expect(force).toBeCloseTo(80000)
		expect(x).toBeCloseTo(0)
		expect(z).toBeCloseTo(0)
	end)

	it("preserves the chassis origin and equal spring settings when balancing is off", function()
		local center, springs = calculateSuspension("Off")
		expect(center).toEqual(Vector3.zero)
		for _, spring in springs do
			expect(spring.Stiffness).toBe(10000)
			expect(spring.Damping).toBe(1000)
			expect(spring.FreeLength).toBe(3)
			expect(spring.LowerLimit).toBeCloseTo(0.2)
			expect(spring.UpperLimit).toBe(3.5)
		end
	end)
end)
