-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ApplicationService = require(ReplicatedStorage.CombatSystemsShared.ApplicationService)
local JestGlobals = require(ReplicatedStorage.Packages.JestGlobals)

-- TEST IMPORTS
local afterEach = JestGlobals.afterEach
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it
local fixtures = ReplicatedStorage.Packages.Project.Fixtures
local ProbeService = require(fixtures.CombatSystemsPlugins.Fixture.Internal.ProbeService)

-- TESTS
describe("ApplicationService", function()
	afterEach(function()
		ApplicationService.shutdown()
		ProbeService.fail = false
		table.clear(ProbeService.calls)
	end)

	it("loads a plugin once and supports a clean restart", function()
		ApplicationService.run({}, {}, { fixtures })
		local startedAgain = pcall(ApplicationService.run, {}, {}, { fixtures })
		expect(startedAgain).toBe(false)
		ApplicationService.shutdown()
		ApplicationService.shutdown()
		ApplicationService.run({}, {}, { fixtures })
		ApplicationService.shutdown()

		expect(ProbeService.calls).toEqual({
			"init", "start", "destroy", "cleanup",
			"init", "start", "destroy", "cleanup",
		})
	end)

	it("releases the current context when a plugin fails to start", function()
		ProbeService.fail = true
		local ok, message = pcall(ApplicationService.run, {}, {}, { fixtures })
		expect(ok).toBe(false)
		expect(string.find(tostring(message), "ProbeService.start failed", 1, true) ~= nil).toBe(true)
		expect(ProbeService.calls).toEqual({ "init", "start", "destroy", "cleanup" })

		ProbeService.fail = false
		ApplicationService.run({}, {}, { fixtures })
		expect(ProbeService.calls[6]).toBe("start")
	end)
end)
