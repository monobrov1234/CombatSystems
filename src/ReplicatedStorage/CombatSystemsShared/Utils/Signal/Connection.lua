--!strict

local module = {}
module.__index = module

-- TYPES
export type Callback = (...any) -> ...any

export type SelfObject = typeof(setmetatable({}, module)) & {
	_connectCallback: Callback,
	_priority: number,
	_disconnectCallback: Callback,
	_disconnected: boolean,
}

-- PUBLIC API
function module.new(callback: Callback, priority: number, disconnectCallback: Callback): SelfObject
	local self = setmetatable({}, module) :: SelfObject
	self._connectCallback = callback
	self._priority = priority
	self._disconnectCallback = disconnectCallback
	self._disconnected = false
	return self
end

function module:getCallback(): Callback
	return self._connectCallback
end

function module:getPriority(): number
	return self._priority
end

function module:disconnect()
	if self._disconnected then return end
	self._disconnectCallback()
	self._disconnected = true
end

return module
