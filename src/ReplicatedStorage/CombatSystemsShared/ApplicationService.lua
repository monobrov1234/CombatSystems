--!strict

local module = {}
local funcs = {}

-- IMPORTS INTERNAL
local ApplicationContext = require(script.Parent.Internal.ApplicationContext)

-- TYPES
type Registration = ApplicationContext.Registration

-- STATE
local context: ApplicationContext.Context?

-- PUBLIC API
function module.run(shared: { ModuleScript }, components: { ModuleScript }, pluginRoots: { Instance })
	assert(not context, "CombatSystems can only run once")
	local application = ApplicationContext.new()
	context = application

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
	application.start(registrations)
end

function module.shutdown()
	if context then context.destroy() end
end

-- INTERNAL FUNCTIONS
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
