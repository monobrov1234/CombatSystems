-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MunitionConfigService = require(ReplicatedStorage.CombatSystemsShared.MunitionSystem.Internal.MunitionConfigService)
local JestGlobals = require(ReplicatedStorage.Packages.JestGlobals)

-- TEST IMPORTS
local it = JestGlobals.it
local describe = JestGlobals.describe
local expect = JestGlobals.expect

-- TESTS
describe("MunitionConfigService", function()
	it("returns the default munition config", function()
		local config = MunitionConfigService.getDefaultConfig()

		expect(config.MaxDistance).toBe(1500)
		expect(config.HeadshotMultiplier).toBe(1.5)
		expect(config.EnableDropoff).toBe(false)
	end)

	it("returns no config for an unknown munition", function()
		expect(MunitionConfigService.getConfig("UnknownMunition")).toBe(nil)
	end)
end)
