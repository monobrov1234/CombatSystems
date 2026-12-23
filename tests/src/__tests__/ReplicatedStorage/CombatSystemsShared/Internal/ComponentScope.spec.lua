-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ComponentScope = require(ReplicatedStorage.CombatSystemsShared.Internal.ComponentScope)
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)
local JestGlobals = require(ReplicatedStorage.Packages.JestGlobals)

-- TEST IMPORTS
local describe = JestGlobals.describe
local expect = JestGlobals.expect
local it = JestGlobals.it

-- TESTS
describe("ComponentScope.listen", function()
	it("forwards Roblox event arguments until the child scope ends", function()
		local scope = ComponentScope.new()
		local child = scope.child()
		local event = Instance.new("BindableEvent")
		local calls = {}
		child.listen(event.Event, function(label, value)
			table.insert(calls, label .. tostring(value))
		end)
		event:Fire("test", 42)
		task.wait()
		child.destroy()
		child.listen(event.Event, function() table.insert(calls, "late") end)
		event:Fire("ignored", 0)
		task.wait()
		expect(calls).toEqual({ "test42" })
		scope.destroy()
		event:Destroy()
	end)

	it("preserves signal priority and cancellation", function()
		local scope = ComponentScope.new()
		local signal = Signal.new()
		local calls = {}
		scope.listen(signal, function() table.insert(calls, "low") end, Signal.Priority.LOW)
		scope.listen(signal, function(cancel)
			table.insert(calls, "high")
			return cancel
		end, Signal.Priority.HIGH)
		signal:fire(true)
		signal:fire(false)
		scope.destroy()
		signal:fire(false)
		expect(calls).toEqual({ "high", "high", "low" })
	end)

	it("detaches an adapter once and ignores callbacks queued before shutdown", function()
		local scope = ComponentScope.new()
		local disconnects = 0
		local count = 0
		local notify
		local function subscribe(callback)
			notify = callback
			return function() disconnects += 1 end
		end
		scope.listen(subscribe, function(value) count += value end)
		notify(2)
		scope.destroy()
		scope.destroy()
		notify(5)
		expect(count).toBe(2)
		expect(disconnects).toBe(1)
	end)
end)
