-- Minimal signal used by the test fakes. It mirrors the Roblox surface the
-- services touch: Connect returns a connection with Disconnect, and Fire calls
-- every connected handler in order.

local Signal = {}
Signal.__index = Signal

function Signal.new()
	local self = setmetatable({}, Signal)
	self._connections = {}
	return self
end

function Signal:Connect(fn)
	local connection = {
		_fn = fn,
		_signal = self,
		_connected = true,
	}

	function connection:Disconnect()
		if not self._connected then
			return
		end
		self._connected = false
		local connections = self._signal._connections
		for index, candidate in ipairs(connections) do
			if candidate == self then
				table.remove(connections, index)
				break
			end
		end
	end

	table.insert(self._connections, connection)
	return connection
end

function Signal:Fire(...)
	-- Snapshot first: a handler may disconnect itself or another handler.
	local snapshot = {}
	for index, connection in ipairs(self._connections) do
		snapshot[index] = connection
	end
	for _, connection in ipairs(snapshot) do
		if connection._connected then
			connection._fn(...)
		end
	end
end

return Signal
