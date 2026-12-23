-- IMPORTS
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ConnectionCleaner = require(ReplicatedStorage.CombatSystemsShared.Utils.ConnectionCleaner)
local Signal = require(ReplicatedStorage.CombatSystemsShared.Utils.Signal)
local JestGlobals = require(ReplicatedStorage.Packages.JestGlobals)

-- TEST IMPORTS
local it = JestGlobals.it
local describe = JestGlobals.describe
local expect = JestGlobals.expect

-- TESTS
describe("ConnectionCleaner", function()
	it("disconnects and removes a registered signal connection", function()
		local signal = Signal.new()
		local cleaner = ConnectionCleaner.new()
		local callCount = 0
		local connection = cleaner:add(signal:connect(function()
			callCount += 1
		end))

		cleaner:disconnect(connection)
		signal:fire()

		expect(callCount).toBe(0)
		expect(#cleaner.connections).toBe(0)
	end)

	it("disconnects all registered signal connections", function()
		local signal = Signal.new()
		local cleaner = ConnectionCleaner.new()
		local callCount = 0

		cleaner:add(signal:connect(function()
			callCount += 1
		end))
		cleaner:add(signal:connect(function()
			callCount += 1
		end))

		cleaner:disconnectAll()
		signal:fire()

		expect(callCount).toBe(0)
		expect(#cleaner.connections).toBe(0)
	end)

	it("returns the connection added to the cleaner", function()
		local cleaner = ConnectionCleaner.new()
		local signal = Signal.new()
		local connection = signal:connect(function() end)

		expect(cleaner:add(connection)).toBe(connection)
	end)
end)

describe("ConnectionCleaner.destroy", function()
	it("forwards Roblox event arguments until the cleaner is destroyed", function()
		local child = ConnectionCleaner.new()
		local event = Instance.new("BindableEvent")
		local calls = {}
		child:add(event.Event:Connect(function(label, value)
			table.insert(calls, label .. tostring(value))
		end))
		event:Fire("test", 42)
		task.wait()
		child:destroy()
		child:add(event.Event:Connect(function() table.insert(calls, "late") end))
		event:Fire("ignored", 0)
		task.wait()
		expect(calls).toEqual({ "test42" })
		event:Destroy()
	end)

	it("preserves signal priority and cancellation", function()
		local cleaner = ConnectionCleaner.new()
		local signal = Signal.new()
		local calls = {}
		cleaner:add(signal:connect(function() table.insert(calls, "low") end, Signal.Priority.LOW))
		cleaner:add(signal:connect(function(cancel)
			table.insert(calls, "high")
			return cancel
		end, Signal.Priority.HIGH))
		signal:fire(true)
		signal:fire(false)
		cleaner:destroy()
		signal:fire(false)
		expect(calls).toEqual({ "high", "high", "low" })
	end)

	it("lets an active handler finish while rejecting its late subscription", function()
		local cleaner = ConnectionCleaner.new()
		local signal = Signal.new()
		local calls = {}
		cleaner:add(signal:connect(function()
			table.insert(calls, "started")
			coroutine.yield()
			cleaner:add(signal:connect(function() table.insert(calls, "late") end))
			table.insert(calls, "finished")
		end))

		local worker = coroutine.create(function() signal:fire() end)
		assert(coroutine.resume(worker))
		cleaner:destroy()
		assert(coroutine.resume(worker))
		signal:fire()
		expect(calls).toEqual({ "started", "finished" })
	end)

	it("immediately disconnects late subscriptions", function()
		local cleaner = ConnectionCleaner.new()
		local event = Instance.new("BindableEvent")
		cleaner:destroy()
		cleaner:destroy()
		local connection = cleaner:add(event.Event:Connect(function() end))
		expect(connection.Connected).toBe(false)
		event:Destroy()
	end)

	it("disconnects subscriptions in registration order", function()
		local cleaner = ConnectionCleaner.new()
		local calls = {}
		cleaner:add({ Disconnect = function() table.insert(calls, "first") end })
		cleaner:add({ Disconnect = function() table.insert(calls, "second") end })
		cleaner:disconnectAll()
		expect(calls).toEqual({ "first", "second" })
	end)

	it("supports reuse after disconnectAll", function()
		local cleaner = ConnectionCleaner.new()
		local signal = Signal.new()
		local calls = 0
		cleaner:add(signal:connect(function() calls += 1 end))
		cleaner:disconnectAll()
		cleaner:add(signal:connect(function() calls += 1 end))
		signal:fire()
		expect(calls).toBe(1)
		cleaner:destroy()
		signal:fire()
		expect(calls).toBe(1)
	end)

	it("rejects cleanup callbacks and threads", function()
		local cleaner = ConnectionCleaner.new()
		local callback = function() end
		for _, invalid in { callback, coroutine.create(callback), {} } do
			local ok = pcall(cleaner.add, cleaner, invalid)
			expect(ok).toBe(false)
		end
		expect(#cleaner.connections).toBe(0)
	end)

	it("disconnects external event connections once", function()
		local cleaner = ConnectionCleaner.new()
		local count = 0
		local connection = { Disconnect = function() count += 1 end }
		cleaner:add(connection)
		cleaner:disconnect(connection)
		cleaner:destroy()
		expect(count).toBe(1)
	end)
end)
