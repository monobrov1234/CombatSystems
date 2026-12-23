--!strict

local module = {}
local funcs = {}

-- IMPORTS INTERNAL
local ComponentScope = require(script.Parent.ComponentScope)

-- TYPES
export type Scope = ComponentScope.Scope
export type Component = {
	init: ((Scope) -> ())?,
	start: ((Scope) -> ())?,
	destroy: (() -> ())?,
}
export type Registration = {
	name: string,
	component: Component,
}
export type Context = {
	start: ({ Registration }) -> (),
	destroy: () -> (),
}
type Entry = {
	name: string,
	component: Component,
	scope: Scope,
}

-- PUBLIC API
function module.new(): Context
	local context = {} :: Context
	local active: { Entry } = {}
	local state = "new"

	local function isClosed(): boolean
		return state == "closed"
	end

	function context.destroy()
		if isClosed() then return end
		state = "closed"
		for index = #active, 1, -1 do
			local entry = active[index]
			local destroy = entry.component.destroy
			if destroy then
				local ok, message = pcall(destroy)
				if not ok then warn("Failed to destroy " .. entry.name, message) end
			end
			entry.scope.destroy()
		end
		table.clear(active)
	end

	function context.start(registrations: { Registration })
		assert(state == "new", "Application context has already been used")
		state = "initializing"
		local seen: { [Component]: boolean } = {}
		local ok, message = xpcall(function(): string?
			for _, registration in ipairs(registrations) do
				if isClosed() then return nil end
				local component = registration.component
				assert(not seen[component], "Duplicate component " .. registration.name)
				seen[component] = true
				local entry = {
					name = registration.name,
					component = component,
					scope = ComponentScope.new(),
				}
				table.insert(active, entry)
				funcs.invoke(entry, "init", component.init)
			end
			if isClosed() then return nil end
			state = "starting"
			for _, entry in ipairs(active) do
				if isClosed() then return nil end
				funcs.invoke(entry, "start", entry.component.start)
			end
			if isClosed() then return nil end
			state = "running"
			return nil
		end, funcs.traceback)
		if not ok then
			context.destroy()
			error(message, 0)
		end
	end

	return context
end

-- INTERNAL FUNCTIONS
function funcs.traceback(message: unknown): string
	return debug.traceback(tostring(message), 2)
end

function funcs.invoke(entry: Entry, phase: string, hook: ((Scope) -> ())?)
	if not hook then return end
	local ok, message = xpcall(function(): string?
		hook(entry.scope)
		return nil
	end, funcs.traceback)
	if not ok then error(entry.name .. "." .. phase .. " failed: " .. tostring(message), 0) end
end

return module
