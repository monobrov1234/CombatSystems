-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local JestGlobals = require(ReplicatedStorage.Packages.JestGlobals)

local VehicleUtil = require(ReplicatedStorage.CombatSystemsShared.VehicleSystem.Internal.VehicleUtil)
local DestructibleObjectConfig = require(ReplicatedStorage.CombatSystemsShared.MunitionSystem.DestructibleObjectConfig)

-- TEST IMPORTS
local it = JestGlobals.it
local describe = JestGlobals.describe
local expect = JestGlobals.expect

-- TESTS
describe("VehicleUtil", function()
	it("validates vehicles with both required tags", function()
		local vehicle = Instance.new("Model")
		vehicle:AddTag("VehicleControl")
		vehicle:AddTag(DestructibleObjectConfig.Tag)

		expect(VehicleUtil.validateVehicle(vehicle)).toBe(true)

		vehicle:Destroy()
	end)

	it("rejects vehicles without the destructible object tag", function()
		local vehicle = Instance.new("Model")
		vehicle:AddTag("VehicleControl")

		expect(VehicleUtil.validateVehicle(vehicle)).toBe(false)

		vehicle:Destroy()
	end)

	it("validates passenger seats by tag", function()
		local seat = Instance.new("Seat")
		seat:AddTag("PassengerSeat")

		expect(VehicleUtil.validatePassengerSeat(seat)).toBe(true)

		seat:Destroy()
	end)

	it("compares the vehicle team attribute with a team's name", function()
		local vehicle = Instance.new("Model")
		vehicle:SetAttribute("VehicleTeam", "Blue")
		local team = { Name = "Blue" } :: any

		expect(VehicleUtil.isVehicleFriendly(vehicle, team)).toBe(true)

		team.Name = "Red"
		expect(VehicleUtil.isVehicleFriendly(vehicle, team)).toBe(false)

		vehicle:Destroy()
	end)
end)
