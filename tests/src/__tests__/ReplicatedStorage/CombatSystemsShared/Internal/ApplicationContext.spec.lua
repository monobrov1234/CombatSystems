-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ApplicationContext = require(ReplicatedStorage.CombatSystemsShared.Internal.ApplicationContext)
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)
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
			init = function(scope)
				table.insert(calls, name .. ".init")
				scope.add(function() table.insert(calls, name .. ".cleanup") end)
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
	it("initializes all dependencies before starting, then closes in reverse order exactly once", function()
		local calls = {}
		local context = ApplicationContext.new()
		context.start({ component("a", calls), component("b", calls) })
		context.destroy()
		context.destroy()
		expect(calls).toEqual({
			"a.init", "b.init", "a.start", "b.start",
			"b.destroy", "b.cleanup", "a.destroy", "a.cleanup",
		})
	end)

	it("cleans up a partially initialized component and never starts later ones", function()
		local calls = {}
		local context = ApplicationContext.new()
		local broken = component("b", calls)
		broken.component.init = function(scope)
			scope.add(function() table.insert(calls, "partial") end)
			error("test failure")
		end
		local ok, message = pcall(context.start, { component("a", calls), broken, component("c", calls) })
		expect(ok).toBe(false)
		expect(string.find(tostring(message), "b.init failed", 1, true) ~= nil).toBe(true)
		expect(calls).toEqual({ "a.init", "b.destroy", "partial", "a.destroy", "a.cleanup" })
	end)

	it("rolls back every initialized component if start fails", function()
		local calls = {}
		local context = ApplicationContext.new()
		local broken = component("a", calls)
		broken.component.start = function() error("test failure") end
		local ok = pcall(context.start, { broken, component("b", calls) })
		expect(ok).toBe(false)
		expect(calls).toEqual({ "a.init", "b.init", "b.destroy", "b.cleanup", "a.destroy", "a.cleanup" })
	end)

	it("rejects duplicate registrations and reuse of a context", function()
		local context = ApplicationContext.new()
		local calls = {}
		local duplicate = component("a", calls)
		local ok = pcall(context.start, { duplicate, duplicate })
		expect(ok).toBe(false)
		expect(calls).toEqual({ "a.init", "a.destroy", "a.cleanup" })
		local reused = pcall(context.start, {})
		expect(reused).toBe(false)
	end)

	it("disconnects Roblox and custom events and disposes resources added after shutdown", function()
		local context = ApplicationContext.new()
		local event = Instance.new("BindableEvent")
		local signal = Signal.new()
		local connection
		local count = 0
		local lifetime
		context.start({ {
			name = "observer",
			component = {
				init = function(scope)
					lifetime = scope
					connection = event.Event:Connect(function() end)
					scope.add(connection)
					scope.child().listen(signal, function() count += 1 end)
				end,
			},
		} })
		signal:fire()
		context.destroy()
		signal:fire()
		expect(count).toBe(1)
		expect(connection.Connected).toBe(false)
		lifetime.add(function() count += 1 end)
		expect(count).toBe(2)
		event:Destroy()
	end)

	it("keeps cleaning up after a failing destroy hook", function()
		local calls = {}
		local broken = component("b", calls)
		broken.component.destroy = function() error("intentional cleanup failure") end
		local context = ApplicationContext.new()
		context.start({ component("a", calls), broken })
		context.destroy()
		expect(calls[#calls]).toBe("a.cleanup")
	end)

	it("destroys owned instances but only disconnects observers of external instances", function()
		local external = Instance.new("Folder")
		local owned = Instance.new("Folder")
		local context = ApplicationContext.new()
		local cleanups = 0
		owned.Parent = external
		context.start({ {
			name = "view",
			component = {
				init = function(scope)
					local child = scope.child(external)
					child.own(owned).add(function() cleanups += 1 end)
				end,
			},
		} })
		context.destroy()
		expect(cleanups).toBe(1)
		expect(owned.Parent).toBeNil()
		local probe = Instance.new("Folder")
		probe.Parent = external
		expect(probe.Parent).toBe(external)
		external:Destroy()
	end)
end)
