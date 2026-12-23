--!strict

local module = {}
local funcs = {}
module.__index = module

-- IMPORTS INTERNAL
local SignalConnection = require(script.Parent.Signal.Connection)

-- TYPES
type ConnectionType = RBXScriptConnection | thread | SignalConnection.SelfObject

export type SelfObject = typeof(setmetatable({}, module)) & {
	connections: { ConnectionType },
}

-- PUBLIC API
function module.new(): SelfObject
	local self = setmetatable({}, module) :: SelfObject
	self.connections = {}
	return self
end

function module:add(connection: ConnectionType): ConnectionType
	local connections = self.connections
	connections[#connections + 1] = connection
	return connection
end

function module.disconnect(self: SelfObject, connection: ConnectionType)
	local index = table.find(self.connections, connection)
	if index then
		funcs.disconnectUniversal(self.connections[index])
		table.remove(self.connections, index)
	end
end

function module.disconnectAll(self: SelfObject)
	for _, connection in ipairs(self.connections) do
		funcs.disconnectUniversal(connection)
	end
	table.clear(self.connections)
end

-- INTERNAL FUNCTIONS
function funcs.disconnectUniversal(connection: ConnectionType)
	if typeof(connection) == "RBXScriptConnection" then
		local rbxConnection = connection :: RBXScriptConnection
		rbxConnection:Disconnect()
	elseif typeof(connection) == "thread" and connection ~= coroutine.running() and coroutine.status(connection) ~= "dead" then
		local threadConnection = connection :: thread
		task.cancel(threadConnection)
	elseif typeof(connection) == "table" then
		local signalConnection = connection :: SignalConnection.SelfObject
		signalConnection:disconnect()
	end
end

return module
