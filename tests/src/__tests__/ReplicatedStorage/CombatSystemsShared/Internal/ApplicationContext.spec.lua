-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ApplicationContext = require(ReplicatedStorage.CombatSystemsShared.Internal.ApplicationContext)
local JestGlobals = require(ReplicatedStorage.Packages.JestGlobals)

-- TEST IMPORTS
local it = JestGlobals.it
local describe = JestGlobals.describe
local expect = JestGlobals.expect

-- INTERNAL FUNCTIONS
local function component(name, calls)
	return {
		name = name,
		component = {
			init = function()
				table.insert(calls, name .. ".init")
			end,
			start = function()
				table.insert(calls, name .. ".start")
			end,
			destroy = function()
				table.insert(calls, name .. ".destroy")
			end,
		},
	}
end

-- TESTS
describe("ApplicationContext", function()
	it("initializes all dependencies before starting and finalizes in reverse order once", function()
		local calls = {}
		local context = ApplicationContext.new()
		context.start({ component("a", calls), component("b", calls) })
		context.destroy()
		context.destroy()
		expect(calls).toEqual({ "a.init", "b.init", "a.start", "b.start", "b.destroy", "a.destroy" })
	end)

	it("invokes optional hooks without arguments", function()
		local counts = {}
		local function record(...)
			table.insert(counts, select("#", ...))
		end
		local context = ApplicationContext.new()
		context.start({
			{ name = "initializer", component = { init = record } },
			{ name = "worker", component = { start = record } },
			{ name = "finalizer", component = { destroy = record } },
		})
		expect(counts).toEqual({ 0, 0 })
		context.destroy()
		expect(counts).toEqual({ 0, 0, 0 })
	end)

	it("stops initialization on failure and finalizes only components reached", function()
		local calls = {}
		local context = ApplicationContext.new()
		local broken = component("b", calls)
		broken.component.init = function() error("test failure") end
		local ok, message = pcall(context.start, { component("a", calls), broken, component("c", calls) })
		expect(ok).toBe(false)
		expect(string.find(tostring(message), "b.init failed", 1, true) ~= nil).toBe(true)
		expect(calls).toEqual({ "a.init", "b.destroy", "a.destroy" })
	end)

	it("stops startup and finalizes initialized components if start fails", function()
		local calls = {}
		local context = ApplicationContext.new()
		local broken = component("a", calls)
		broken.component.start = function() error("test failure") end
		local ok = pcall(context.start, { broken, component("b", calls) })
		expect(ok).toBe(false)
		expect(calls).toEqual({ "a.init", "b.init", "b.destroy", "a.destroy" })
	end)

	it("keeps finalizing after a failing destroy hook", function()
		local calls = {}
		local broken = component("b", calls)
		broken.component.destroy = function() error("intentional cleanup failure") end
		local context = ApplicationContext.new()
		context.start({ component("a", calls), broken })
		context.destroy()
		expect(calls[#calls]).toBe("a.destroy")
	end)

	it("does not start later components if shutdown begins during startup", function()
		local calls = {}
		local context = ApplicationContext.new()
		local first = component("a", calls)
		first.component.start = context.destroy
		context.start({ first, component("b", calls) })
		expect(calls).toEqual({ "a.init", "b.init", "b.destroy", "a.destroy" })
	end)
end)
