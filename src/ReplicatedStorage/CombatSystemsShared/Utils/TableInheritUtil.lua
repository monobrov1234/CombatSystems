--!strict

local module = {}
local funcs = {}

-- PUBLIC API
function module.inheritConfig(configs: { { [any]: any } }): { [any]: any }
	assert(typeof(configs) == "table" and #configs > 0, "configs must be a non-empty array")

	local result: { [any]: any } = funcs.deepCopy(configs[#configs])
	for i = #configs - 1, 1, -1 do
		local cfg = configs[i]
		if cfg ~= nil then
			assert(typeof(cfg) == "table", "Config at index " .. tostring(i) .. " is not a table")
			result = funcs.deepMerge(result, cfg)
		end
	end

	return result
end

-- INTERNAL FUNCTIONS
function funcs.deepCopy(value: any): any
	if typeof(value) ~= "table" then return value end

	local copy: { [any]: any } = {}
	for k: any, v in pairs(value) do
		copy[k] = funcs.deepCopy(v)
	end

	return copy
end

function funcs.deepMerge(base: any, override: { [any]: any }): any
	local result: any = funcs.deepCopy(base)

	for k: any, v in pairs(override) do
		if typeof(v) == "table" then
			local baseChild = base[k]
			if typeof(baseChild) == "table" then
				result[k] = funcs.deepMerge(baseChild, v)
			else
				result[k] = funcs.deepCopy(v)
			end
		else
			result[k] = v
		end
	end

	return result
end

return module
