-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local JestGlobals = require(ReplicatedStorage.Packages.JestGlobals)

-- TEST IMPORTS
local beforeEach = JestGlobals.beforeEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local jest = JestGlobals.jest
local fixtures = ReplicatedStorage.Packages.Project.Fixtures

-- TESTS
describe("ApplicationService", function()
	local ApplicationService
	local ProbeService

	local function run()
		ApplicationService.run({}, {}, { fixtures })
	end

	beforeEach(function()
		jest.resetModules()
		ApplicationService = require(ReplicatedStorage.CombatSystemsShared.ApplicationService)
		ProbeService = require(fixtures.CombatSystemsPlugins.Fixture.Internal.ProbeService)
	end)

	it("loads a plugin once and rejects a second run even after shutdown", function()
		run()
		expect(run).toThrow("CombatSystems can only run once")
		ApplicationService.shutdown()
		ApplicationService.shutdown()
		expect(run).toThrow("CombatSystems can only run once")
		expect(ProbeService.calls).toEqual({ "init", "start", "destroy" })
	end)

	it("reports a failed plugin and prevents another startup attempt", function()
		ProbeService.fail = true
		local ok, message = pcall(run)
		expect(ok).toBe(false)
		expect(string.find(tostring(message), "ProbeService.start failed", 1, true) ~= nil).toBe(true)
		ProbeService.fail = false
		expect(run).toThrow("CombatSystems can only run once")
		ApplicationService.shutdown()
		expect(ProbeService.calls).toEqual({ "init", "start", "destroy" })
	end)

	it("rejects duplicate components across manifests before initialization", function()
		local probe = fixtures.CombatSystemsPlugins.Fixture.Internal.ProbeService
		local ok, message = pcall(ApplicationService.run, { probe }, {}, { fixtures })
		expect(ok).toBe(false)
		expect(string.find(tostring(message), "Duplicate component", 1, true) ~= nil).toBe(true)
		expect(ProbeService.calls).toEqual({})
	end)
end)
