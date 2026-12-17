--[[
	Signal.lua
	Lightweight dependency-free signal implementation (FastSignal-style).
	Used everywhere instead of BindableEvents for zero-latency, typed callbacks.
]]

local Signal = {}
Signal.__index = Signal

local Connection = {}
Connection.__index = Connection

function Connection.new(signal, fn)
	local self = setmetatable({}, Connection)
	self._signal = signal
	self._fn = fn
	self.Connected = true
	return self
end

function Connection:Disconnect()
	if not self.Connected then
		return
	end
	self.Connected = false
	local handlers = self._signal._handlers
	for i = 1, #handlers do
		if handlers[i] == self then
			table.remove(handlers, i)
			break
		end
	end
end

Connection.Destroy = Connection.Disconnect

function Signal.new()
	local self = setmetatable({}, Signal)
	self._handlers = {}
	self._waitQueue = {}
	return self
end

function Signal:Connect(fn)
	assert(type(fn) == "function", "Signal:Connect expects a function")
	local connection = Connection.new(self, fn)
	table.insert(self._handlers, connection)
	return connection
end

function Signal:Once(fn)
	local connection
	connection = self:Connect(function(...)
		connection:Disconnect()
		fn(...)
	end)
	return connection
end

function Signal:Fire(...)
	local args = table.pack(...)
	for _, connection in ipairs(table.clone(self._handlers)) do
		if connection.Connected then
			task.spawn(connection._fn, table.unpack(args, 1, args.n))
		end
	end
	local queue = self._waitQueue
	if #queue > 0 then
		self._waitQueue = {}
		for _, thread in ipairs(queue) do
			task.spawn(thread, table.unpack(args, 1, args.n))
		end
	end
end

function Signal:Wait()
	table.insert(self._waitQueue, coroutine.running())
	return coroutine.yield()
end

function Signal:DisconnectAll()
	for _, connection in ipairs(self._handlers) do
		connection.Connected = false
	end
	table.clear(self._handlers)
end

Signal.Destroy = Signal.DisconnectAll

return Signal
