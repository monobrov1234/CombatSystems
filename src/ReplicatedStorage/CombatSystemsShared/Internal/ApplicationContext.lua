--!strict

local module = {}

-- TYPES
export type Component = {
	init: (() -> ())?,
	start: (() -> ())?,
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

-- PUBLIC API
function module.new(): Context
	local context = {} :: Context
	local finalizers: { Registration } = {}
	local started = false
	local closed = false

	local function invoke(entry: Registration, phase: string, hook: (() -> ...unknown)?)
		if not hook then return end
		local ok, message = xpcall(hook, debug.traceback)
		if ok then return end

		local reason = entry.name .. "." .. phase .. " failed: " .. tostring(message)
		if phase == "destroy" then
			warn(reason)
			return
		end
		context.destroy()
		error(reason, 0)
	end

	function context.destroy()
		if closed then return end
		closed = true
		for index = #finalizers, 1, -1 do
			local entry = finalizers[index]
			invoke(entry, "destroy", entry.component.destroy)
		end
		table.clear(finalizers)
	end

	function context.start(registrations: { Registration })
		assert(not started and not closed, "Application context has already been used")
		started = true
		local seen: { [Component]: boolean } = {}
		for _, entry in registrations do
			assert(not seen[entry.component], "Duplicate component " .. entry.name)
			seen[entry.component] = true
		end

		for _, entry in registrations do
			if closed then return end
			if entry.component.destroy then table.insert(finalizers, entry) end
			invoke(entry, "init", entry.component.init)
		end
		for _, entry in registrations do
			if closed then return end
			invoke(entry, "start", entry.component.start)
		end
	end

	return context
end

return module
