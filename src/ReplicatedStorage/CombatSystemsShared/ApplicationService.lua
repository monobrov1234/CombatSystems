--!strict

local module = {}
local funcs = {}

-- IMPORTS INTERNAL
local ApplicationContext = require(script.Parent.Internal.ApplicationContext)

-- TYPES
export type Scope = ApplicationContext.Scope
type Registration = ApplicationContext.Registration

-- STATE
local current: ApplicationContext.Context?

-- PUBLIC API
function module.run(shared: { ModuleScript }, components: { ModuleScript }, pluginRoots: { Instance })
	assert(not current, "CombatSystems is already running")
	local context = ApplicationContext.new()
	current = context

	local ok, message = xpcall(function(): string?
		local registrations: { Registration } = {}
		funcs.register(registrations, shared)
		funcs.register(registrations, components)
		for _, root in ipairs(pluginRoots) do
			local plugins = root:FindFirstChild("CombatSystemsPlugins")
			if not plugins then continue end
			local folders = plugins:GetChildren()
			table.sort(folders, function(a: Instance, b: Instance) return a.Name < b.Name end)
			for _, folder in ipairs(folders) do
				local manifest = folder:FindFirstChild("Components")
				if not manifest or not manifest:IsA("ModuleScript") then continue end
				funcs.register(registrations, require(manifest) :: { ModuleScript })
			end
		end
		if current == context then context.start(registrations) end
		return nil
	end, funcs.traceback)
	if not ok then
		context.destroy()
		if current == context then current = nil end
		error(message, 0)
	end
end

function module.shutdown()
	local context = current
	if not context then return end
	current = nil
	context.destroy()
end

-- INTERNAL FUNCTIONS
function funcs.traceback(message: unknown): string
	return debug.traceback(tostring(message), 2)
end

function funcs.register(registrations: { Registration }, scripts: { ModuleScript })
	for _, source in ipairs(scripts) do
		local component = require(source) :: ApplicationContext.Component
		assert(type(component) == "table", "Invalid component " .. source:GetFullName())
		table.insert(registrations, {
			name = source:GetFullName(),
			component = component,
		})
	end
end

return module
