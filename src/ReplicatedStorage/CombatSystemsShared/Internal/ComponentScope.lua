--!strict

local module = {}
local funcs = {}

-- IMPORTS
local RunService = game:GetService("RunService")

-- IMPORTS INTERNAL
local Signal = require(script.Parent.Parent.Utils.Signal)
local SignalConnection = require(script.Parent.Parent.Utils.Signal.Connection)

-- TYPES
type Cleanup = () -> ()
type Adapter<Args...> = ((Args...) -> ()) -> Cleanup
type Event<Args...> = RBXScriptSignal<Args...> | Signal.Event<Args...> | Adapter<Args...>
type Resource = RBXScriptConnection | thread | Cleanup | SignalConnection.SelfObject

export type Scope = {
	add: (Resource) -> (),
	listen: <Args...>(Event<Args...>, (Args...) -> ...unknown, number?) -> (),
	delay: (number, Cleanup) -> (),
	every: (number, Cleanup) -> (),
	spawn: (Cleanup) -> (),
	child: (Instance?) -> Scope,
	own: (Instance) -> Scope,
	destroy: () -> (),
}

-- PUBLIC API
function module.new(): Scope
	local resources: { Resource } = {}
	local closed = false
	local scope = {} :: Scope

	function scope.add(resource: Resource)
		if closed then
			funcs.dispose(resource)
		else
			table.insert(resources, resource)
		end
	end

	function scope.listen<Args...>(event: Event<Args...>, handler: (Args...) -> ...unknown, priority: number?)
		if closed then return end
		local function dispatch(...: Args...)
			if not closed then handler(...) end
		end

		if type(event) == "function" then
			scope.add(event(dispatch))
		elseif typeof(event) == "RBXScriptSignal" then
			local signal = event :: RBXScriptSignal<Args...>
			scope.add(signal:Connect(dispatch))
		else
			local signal = event :: Signal.Event<Args...>
			scope.add(signal:connect(handler, priority))
		end
	end

	function scope.child(owner: Instance?): Scope
		local child = module.new()
		child.add(function()
			local index = table.find(resources, child.destroy)
			if index then table.remove(resources, index) end
		end)
		if owner then child.listen(owner.Destroying, child.destroy) end
		scope.add(child.destroy)
		return child
	end

	function scope.own(instance: Instance): Scope
		local owned = scope.child()
		local destroyed = false
		owned.add(function()
			if not destroyed then instance:Destroy() end
		end)
		owned.listen(instance.Destroying, function()
			destroyed = true
			owned.destroy()
		end)
		return owned
	end

	local function worker(callback: Cleanup): thread
		local thread = coroutine.create(function()
			local ok, message = pcall(callback)
			local index = table.find(resources, coroutine.running())
			if index then table.remove(resources, index) end
			if not ok then error(message, 0) end
		end)
		scope.add(thread)
		return thread
	end

	function scope.delay(seconds: number, callback: Cleanup)
		if not closed then task.delay(seconds, worker(callback)) end
	end

	function scope.every(seconds: number, callback: Cleanup)
		assert(seconds > 0, "Expected a positive interval")
		if closed then return end
		local elapsed = 0

		-- SUBSCRIPTIONS
		scope.listen(RunService.Heartbeat, function(deltaTime: number)
			elapsed += deltaTime
			if elapsed < seconds then return end
			elapsed %= seconds
			callback()
		end)
	end

	function scope.spawn(callback: Cleanup)
		if not closed then task.spawn(worker(callback)) end
	end

	function scope.destroy()
		if closed then return end
		closed = true
		while #resources > 0 do
			local resource = table.remove(resources)
			if resource then funcs.dispose(resource) end
		end
	end

	return scope
end

-- INTERNAL FUNCTIONS
function funcs.dispose(resource: Resource)
	local ok, message = pcall(function()
		if typeof(resource) == "RBXScriptConnection" then
			(resource :: RBXScriptConnection):Disconnect()
		elseif typeof(resource) == "thread" then
			if resource ~= coroutine.running() and coroutine.status(resource) ~= "dead" then task.cancel(resource) end
		elseif typeof(resource) == "function" then
			resource()
		else
			(resource :: SignalConnection.SelfObject):disconnect()
		end
	end)
	if not ok then warn("Component cleanup failed", message) end
end

return module
