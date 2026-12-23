-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local JestGlobals = require(ReplicatedStorage.Packages.JestGlobals)
local WheelRigService = require(ServerScriptService.CombatSystemsServer.VehicleSystem.Rig.Internal.Rigger.Tracked.WheelRigService)

-- TEST IMPORTS
local describe = JestGlobals.describe
local it = JestGlobals.it
local expect = JestGlobals.expect

-- TESTS
describe("Tracked WheelRigService", function()
	it("requires a valid side for every track wheel", function()
		local vehicle = Instance.new("Model")
		local tracks = Instance.new("Model")
		tracks.Parent = vehicle
		local wheel = Instance.new("Part")
		wheel:AddTag("Wheel")
		wheel.Parent = tracks

		expect(function()
			WheelRigService.collectWheels(vehicle, tracks)
		end).toThrow()

		wheel:SetAttribute("TrackSide", "R")
		expect(WheelRigService.collectWheels(vehicle, tracks)[1]).toBe(wheel)
		vehicle:Destroy()
	end)

	it("keeps an existing ball wheel as the only collider", function()
		local wheel = Instance.new("Part")
		wheel.Shape = Enum.PartType.Ball
		local visual = Instance.new("Part")
		visual.Parent = wheel

		WheelRigService.createBallColliders({ wheel })

		expect(wheel.CanCollide).toBe(true)
		expect(visual.CanCollide).toBe(false)
		expect(wheel:FindFirstChild("WheelCollider")).toBe(nil)
		wheel:Destroy()
	end)
end)
