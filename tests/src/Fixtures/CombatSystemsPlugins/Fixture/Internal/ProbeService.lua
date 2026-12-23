--!strict

local module = {}

-- STATE
module.calls = {} :: { string }
module.fail = false

-- PUBLIC API
function module.init()
	table.insert(module.calls, "init")
end

function module.start()
	table.insert(module.calls, "start")
	if module.fail then error("Fixture failed") end
end

function module.destroy()
	table.insert(module.calls, "destroy")
end

return module
