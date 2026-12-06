-- Fake Players container. It implements the small surface DataService uses:
-- PlayerAdded, PlayerRemoving, GetPlayers, and player.Parent identity.

local Signal = require("./Signal")

local FakePlayers = {}
FakePlayers.__index = FakePlayers

function FakePlayers.new()
	local self = setmetatable({}, FakePlayers)
	self.PlayerAdded = Signal.new()
	self.PlayerRemoving = Signal.new()
	self._players = {}
	return self
end

function FakePlayers:GetPlayers()
	local players = {}
	for index, player in ipairs(self._players) do
		players[index] = player
	end
	return players
end

function FakePlayers:addPlayer(userId, name)
	local player = {
		UserId = userId,
		Name = name or ("Player" .. tostring(userId)),
		Parent = self,
		kicks = {},
	}

	function player:Kick(message)
		table.insert(self.kicks, message)
	end

	table.insert(self._players, player)
	self.PlayerAdded:Fire(player)
	return player
end

function FakePlayers:removePlayer(player)
	for index, candidate in ipairs(self._players) do
		if candidate == player then
			table.remove(self._players, index)
			break
		end
	end
	player.Parent = nil
	self.PlayerRemoving:Fire(player)
end

return FakePlayers
