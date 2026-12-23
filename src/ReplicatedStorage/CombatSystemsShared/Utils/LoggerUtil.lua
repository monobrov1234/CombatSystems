--!strict

local module = {}
local funcs = {}
module.__index = module

-- IMPORTS INTERNAL
local CombatSystemsConfig = require(script.Parent.Parent.CombatSystemsConfig)

-- TYPES
export type SelfObject = typeof(setmetatable({}, module)) & {
	name: string,
}

-- STATE
module.Level = CombatSystemsConfig.LogLevel

-- PUBLIC API
function module.new(name: string): SelfObject
	local self = setmetatable({}, module) :: SelfObject
	self.name = name
	return self
end

function module.info(self: SelfObject, message: string, ...: any)
	if not funcs.shouldLog("INFO") then return end
	funcs.emit("INFO", self.name, funcs.formatTemplate(message, ...), false)
end

function module.warn(self: SelfObject, message: string, ...: any)
	if not funcs.shouldLog("INFO") then return end
	funcs.emit("WARN", self.name, funcs.formatTemplate(message, ...), true)
end

function module.error(self: SelfObject, message: string, ...: any)
	if not funcs.shouldLog("INFO") then return end
	funcs.emit("ERROR", self.name, funcs.formatTemplate(message, ...), true)
end

function module.debug(self: SelfObject, message: string, ...: any)
	if not funcs.shouldLog("DEBUG") then return end
	funcs.emit("DEBUG", self.name, funcs.formatTemplate(message, ...), false)
end

function module.trace(self: SelfObject, message: string, ...: any)
	if not funcs.shouldLog("TRACE") then return end
	funcs.emit("TRACE", self.name, funcs.formatTemplate(message, ...), false)
end

-- INTERNAL FUNCTIONS
function funcs.shouldLog(method: "INFO" | "DEBUG" | "TRACE"): boolean
	local lvl = module.Level
	if lvl == "OFF" then return false end
	if method == "TRACE" then return lvl == "TRACE" end
	if method == "DEBUG" then return lvl == "DEBUG" or lvl == "TRACE" end
	return lvl == "INFO" or lvl == "DEBUG" or lvl == "TRACE"
end

function funcs.tryFormatWithSpec(value: any, spec: string): string
	local fmt = "%" .. spec

	local ok, result = pcall(string.format, fmt, value)
	if ok then return result end
	return tostring(value)
end

function funcs.formatTemplate(template: string, ...: any): string
	local argCount = select("#", ...)
	if argCount == 0 then
		return template
	end

	local packedArgs = table.pack(...)

	local parts: { string } = {}

	local nextArgIndex = 1

	local i = 1
	local len = #template

	while i <= len do
		local ch = string.sub(template, i, i)

		if ch == "{" then
			local closeIndex = string.find(template, "}", i + 1, true)
			if closeIndex == nil then
				parts[#parts + 1] = ch
				i += 1
				continue
			end

			local inside = string.sub(template, i + 1, closeIndex - 1)

			local isPlain = (inside == "") -- {}
			local isFormat = (string.sub(inside, 1, 1) == ":") -- {:...}

			if (isPlain or isFormat) and nextArgIndex <= argCount then
				local value = packedArgs[nextArgIndex]
				nextArgIndex += 1

				if isPlain then
					parts[#parts + 1] = tostring(value)
				else
					local spec = string.sub(inside, 2) -- remove leading ':'
					if spec == "" then
						parts[#parts + 1] = tostring(value)
					else
						parts[#parts + 1] = funcs.tryFormatWithSpec(value, spec)
					end
				end

				i = closeIndex + 1
				continue
			end

			parts[#parts + 1] = string.sub(template, i, closeIndex)
			i = closeIndex + 1
		else
			parts[#parts + 1] = ch
			i += 1
		end
	end

	if nextArgIndex <= argCount then
		for idx = nextArgIndex, argCount do
			parts[#parts + 1] = " "
			parts[#parts + 1] = tostring(packedArgs[idx])
		end
	end

	return table.concat(parts)
end

function funcs.emit(levelName: string, loggerName: string, message: string, useWarn: boolean)
	local line = string.format("[%s] [%s] %s", levelName, loggerName, message)
	if useWarn then
		warn(line)
	else
		print(line)
	end
end

return module
