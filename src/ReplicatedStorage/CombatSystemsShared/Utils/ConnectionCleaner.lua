--!strict

local module = {}
local funcs = {}
module.__index = module

-- IMPORTS INTERNAL
local SignalConnection = require(script.Parent.Signal.Connection)

-- TYPES
type ExternalConnection = { Disconnect: (ExternalConnection) -> () }
type EventConnection = RBXScriptConnection | SignalConnection.SelfObject | ExternalConnection
export type SelfObject = typeof(setmetatable({}, module)) & {
	connections: { EventConnection },
	_destroyed: boolean,
}

-- PUBLIC API
function module.new(): SelfObject
	local self = setmetatable({}, module) :: SelfObject
	self.connections = {}
	self._destroyed = false
	return self
end

function module.add<T>(self: SelfObject, connection: T & EventConnection): T
	assert(funcs.isConnection(connection), "Expected an event connection")
	if self._destroyed then
		funcs.disconnect(connection)
	else
		table.insert(self.connections, connection)
	end
	return connection
end

function module.disconnect(self: SelfObject, connection: EventConnection)
	local index = table.find(self.connections, connection)
	if not index then return end
	funcs.disconnect(connection)
	table.remove(self.connections, index)
end

function module.disconnectAll(self: SelfObject)
	for _, connection in ipairs(self.connections) do
		funcs.disconnect(connection)
	end
	table.clear(self.connections)
end

function module:destroy()
	self = self :: SelfObject
	if self._destroyed then return end
	self._destroyed = true
	self:disconnectAll()
end

-- INTERNAL FUNCTIONS
function funcs.isConnection(connection: EventConnection): boolean
	if typeof(connection) == "RBXScriptConnection" then return true end
	if type(connection) ~= "table" then return false end
	return type((connection :: ExternalConnection).Disconnect) == "function"
		or type((connection :: SignalConnection.SelfObject).disconnect) == "function"
end

function funcs.disconnect(connection: EventConnection)
	if typeof(connection) == "RBXScriptConnection" then
		(connection :: RBXScriptConnection):Disconnect()
	elseif (connection :: ExternalConnection).Disconnect then
		(connection :: ExternalConnection):Disconnect()
	else
		(connection :: SignalConnection.SelfObject):disconnect()
	end
end

return module
