-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local JestGlobals = require(ReplicatedStorage.Packages.JestGlobals)
local WheelRigService = require(ServerScriptService.CombatSystemsServer.VehicleSystem.Rig.Internal.Rigger.Wheeled.WheelRigService)

-- TEST IMPORTS
local describe = JestGlobals.describe
local it = JestGlobals.it
local expect = JestGlobals.expect

-- TESTS
describe("Wheeled WheelRigService", function()
	it("names only steering mounts and preserves wheel order", function()
		local container = Instance.new("Model")
		local wheels = {}
		local mounts = {}
		for i = 1, 3 do
			local wheel = Instance.new("Part")
			wheel.Parent = container
			wheels[i] = wheel
			mounts[i] = Instance.new("Attachment")
			mounts[i].Parent = wheel
		end
		wheels[1]:SetAttribute("SteeringDirection", "R")
		wheels[3]:SetAttribute("SteeringDirection", "L")

		local steering = WheelRigService.collectSteering(wheels, container)
		WheelRigService.setupSteering(mounts, steering)

		expect(mounts[1].Name).toBe("AttachmentSR")
		expect(mounts[2].Name).toBe("Attachment")
		expect(mounts[3].Name).toBe("AttachmentSL")
		container:Destroy()
	end)
end)
