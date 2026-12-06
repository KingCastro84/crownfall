--!strict

-- DataService owns the player profile lifecycle: load with ProfileStore's
-- session lock, migrate and validate before touching live data, index
-- creatures, save on demand, and shut down cleanly.
--
-- Dependencies are injected so the service can be exercised headlessly.
-- Bootstrap wires the real Roblox implementations.

local DataService = {}
DataService.__index = DataService

export type Dependencies = {
	Config: any,
	ProfileStore: any,
	PlayerData: any,
	CreatureData: any,
	Chronicle: any,
	Inventory: any,
	Migrations: any,
	MigrationRegistry: { [number]: (data: any) -> any },
	Players: any,
	BindToClose: (callback: () -> ()) -> (),
	Wait: (seconds: number) -> (),
	Now: () -> number,
	GenerateId: () -> string,
	Log: (message: string, ...any) -> (),
	Kick: (player: any, message: string) -> (),
}

export type CreatureEntry = {
	player: any,
	profile: any,
	creature: any,
}

export type Service = {
	_deps: Dependencies,
	_store: any,
	_profiles: { [any]: any },
	_loading: { [any]: boolean },
	_creatures: { [string]: CreatureEntry },
	_loadedCallbacks: { (player: any, data: any) -> () },
	_connections: { any },
	_started: boolean,

	start: (self: Service) -> (),
	stop: (self: Service) -> (),
	save: (self: Service, player: any) -> boolean,
	getProfile: (self: Service, player: any) -> any?,
	getData: (self: Service, player: any) -> any?,
	isLoaded: (self: Service, player: any) -> boolean,
	addCreature: (self: Service, player: any, creature: any) -> (boolean, string?),
	findCreature: (self: Service, creatureId: string) -> CreatureEntry?,
	onProfileLoaded: (self: Service, callback: (player: any, data: any) -> ()) -> (),
	_loadPlayer: (self: Service, player: any) -> (),
	_prepare: (self: Service, player: any, profile: any) -> (boolean, string?),
	_indexCreatures: (self: Service, player: any, profile: any) -> (),
	_unindexCreatures: (self: Service, player: any) -> (),
	_unloadPlayer: (self: Service, player: any) -> (),
	_handleSessionEnd: (self: Service, player: any) -> (),
	_shutdown: (self: Service) -> (),
}

local function deepCopy(value: any): any
	if typeof(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in pairs(value) do
		copy[key] = deepCopy(item)
	end
	return copy
end

function DataService.new(dependencies: Dependencies): Service
	local self = setmetatable({}, DataService) :: any
	self._deps = dependencies
	self._store = dependencies.ProfileStore.New(dependencies.Config.Data.StoreName)
	self._profiles = {}
	self._loading = {}
	self._creatures = {}
	self._loadedCallbacks = {}
	self._connections = {}
	self._started = false
	return self
end

function DataService.start(self: Service)
	if self._started then
		error("DataService:start() called twice", 2)
	end
	self._started = true

	local players = self._deps.Players
	table.insert(
		self._connections,
		players.PlayerAdded:Connect(function(player: any)
			self:_loadPlayer(player)
		end)
	)
	table.insert(
		self._connections,
		players.PlayerRemoving:Connect(function(player: any)
			self:_unloadPlayer(player)
		end)
	)
	self._deps.BindToClose(function()
		self:_shutdown()
	end)

	for _, player in players:GetPlayers() do
		self:_loadPlayer(player)
	end
end

function DataService.stop(self: Service)
	for _, connection in self._connections do
		connection:Disconnect()
	end
	self._connections = {}
	self:_shutdown()
	self._started = false
end

function DataService._loadPlayer(self: Service, player: any)
	if self._profiles[player] ~= nil or self._loading[player] == true then
		return
	end
	self._loading[player] = true

	local deps = self._deps
	local attempts = deps.Config.Data.LoadAttempts
	local profile: any = nil

	for attempt = 1, attempts do
		profile = self._store:StartSessionAsync(tostring(player.UserId), {
			Cancel = function(): boolean
				return player.Parent ~= deps.Players
			end,
		})
		if profile ~= nil then
			break
		end
		if player.Parent ~= deps.Players then
			break
		end
		-- Say so on every failure. A silent retry loop is indistinguishable from a
		-- hang, and a DataStore auth error (HTTP 401 / code 9002) only shows up
		-- here as a repeated attempt count.
		deps.Log(
			string.format(
				"[DataService] load attempt %d/%d failed for %s (%d)",
				attempt,
				attempts,
				tostring(player.Name),
				player.UserId
			)
		)
		if attempt < attempts then
			deps.Wait(deps.Config.Data.LoadRetryDelaySeconds * attempt)
		end
	end

	self._loading[player] = nil

	if profile == nil then
		if player.Parent == deps.Players then
			deps.Log(string.format("[DataService] failed to load profile for %s (%d)", tostring(player.Name), player.UserId))
			deps.Kick(player, deps.Config.Data.LoadFailedMessage)
		end
		return
	end

	local prepared, prepareErr = self:_prepare(player, profile)
	if not prepared then
		deps.Log(
			string.format(
				"[DataService] rejected profile for %s (%d): %s",
				tostring(player.Name),
				player.UserId,
				tostring(prepareErr)
			)
		)
		-- _prepare works on a copy. The original data was never touched, so this
		-- final save writes it back unchanged instead of overwriting a corrupt
		-- or newer profile.
		profile:EndSession()
		if player.Parent == deps.Players then
			deps.Kick(player, deps.Config.Data.CorruptDataMessage)
		end
		return
	end

	self._profiles[player] = profile
	self:_indexCreatures(player, profile)

	profile.OnSessionEnd:Connect(function()
		self:_handleSessionEnd(player)
	end)

	for _, callback in self._loadedCallbacks do
		local callbackOk, callbackErr = pcall(callback, player, profile.Data)
		if not callbackOk then
			deps.Log(string.format("[DataService] loaded callback failed: %s", tostring(callbackErr)))
		end
	end

	deps.Log(string.format("[DataService] loaded %s (%d)", tostring(player.Name), player.UserId))
end

function DataService._prepare(self: Service, player: any, profile: any): (boolean, string?)
	local deps = self._deps
	local current = profile.Data
	if typeof(current) ~= "table" then
		return false, "profile data is not a table"
	end

	local candidate: any
	if next(current) == nil then
		local ok, newData, err = deps.PlayerData.new(player.UserId, deps.Now(), deps.Config.Data.SchemaVersion)
		if not ok then
			return false, tostring(err)
		end
		candidate = newData
	else
		-- Work on a copy. A failed validation must leave the saved data intact.
		candidate = deepCopy(current)
	end

	local migrateOk, migratedData, migrateErr =
		deps.Migrations.migrate(candidate, deps.Config.Data.SchemaVersion, deps.MigrationRegistry)
	if not migrateOk then
		return false, tostring(migrateErr)
	end
	candidate = migratedData

	local dataOk, dataErr = deps.PlayerData.validate(candidate, deps.Inventory.validate)
	if not dataOk then
		return false, tostring(dataErr)
	end
	if candidate.ownerUserId ~= player.UserId then
		return false, "profile owner does not match player"
	end

	local limits = {
		maxHunger = deps.Config.Creature.MaxHunger,
		maxGrowth = deps.Config.Creature.MaxGrowth,
		maxInjuries = deps.Config.Creature.MaxInjuries,
	}
	for creatureId, creature in pairs(candidate.creatures) do
		local creatureOk, creatureErr = deps.CreatureData.validate(creature, limits)
		if not creatureOk then
			return false, string.format("creature %s: %s", tostring(creatureId), tostring(creatureErr))
		end
		local chronicleOk, chronicleErr = deps.Chronicle.validate(creature.chronicle)
		if not chronicleOk then
			return false, string.format("creature %s chronicle: %s", tostring(creatureId), tostring(chronicleErr))
		end
	end

	profile.Data = candidate
	return true, nil
end

function DataService._indexCreatures(self: Service, player: any, profile: any)
	self:_unindexCreatures(player)
	for creatureId, creature in pairs(profile.Data.creatures) do
		self._creatures[creatureId] = {
			player = player,
			profile = profile,
			creature = creature,
		}
	end
end

function DataService._unindexCreatures(self: Service, player: any)
	for creatureId, entry in pairs(self._creatures) do
		if entry.player == player then
			self._creatures[creatureId] = nil
		end
	end
end

function DataService._unloadPlayer(self: Service, player: any)
	local profile = self._profiles[player]
	if profile == nil then
		-- A load may still be in flight. Its Cancel callback will stop it.
		return
	end

	self._profiles[player] = nil
	self:_unindexCreatures(player)
	profile:EndSession()
	self._deps.Log(string.format("[DataService] unloaded %s (%d)", tostring(player.Name), player.UserId))
end

function DataService._handleSessionEnd(self: Service, player: any)
	if self._profiles[player] == nil then
		return
	end

	self._profiles[player] = nil
	self:_unindexCreatures(player)
	if player.Parent == self._deps.Players then
		self._deps.Log(string.format("[DataService] session ended for %s (%d)", tostring(player.Name), player.UserId))
		self._deps.Kick(player, self._deps.Config.Data.SessionLostMessage)
	end
end

function DataService._shutdown(self: Service)
	local deps = self._deps
	local startedAt = deps.Now()

	for player, profile in pairs(self._profiles) do
		if deps.Now() - startedAt >= deps.Config.Data.ShutdownTimeoutSeconds then
			deps.Log("[DataService] shutdown timeout reached; remaining profiles rely on autosave")
			break
		end
		self._profiles[player] = nil
		self:_unindexCreatures(player)
		profile:EndSession()
	end
end

function DataService.save(self: Service, player: any): boolean
	local profile = self._profiles[player]
	if profile == nil then
		return false
	end
	if not profile:IsActive() then
		return false
	end
	profile:Save()
	return true
end

function DataService.getProfile(self: Service, player: any): any?
	return self._profiles[player]
end

function DataService.getData(self: Service, player: any): any?
	local profile = self._profiles[player]
	if profile == nil then
		return nil
	end
	return profile.Data
end

function DataService.isLoaded(self: Service, player: any): boolean
	return self._profiles[player] ~= nil
end

-- The only sanctioned way to give a loaded player a new creature. Writing
-- straight to profile.Data would leave the creature invisible to findCreature,
-- and therefore to ChronicleService, until the next rejoin.
function DataService.addCreature(self: Service, player: any, creature: any): (boolean, string?)
	local deps = self._deps
	local profile = self._profiles[player]
	if profile == nil then
		return false, "player is not loaded"
	end

	local limits = {
		maxHunger = deps.Config.Creature.MaxHunger,
		maxGrowth = deps.Config.Creature.MaxGrowth,
		maxInjuries = deps.Config.Creature.MaxInjuries,
	}
	local creatureOk, creatureErr = deps.CreatureData.validate(creature, limits)
	if not creatureOk then
		return false, tostring(creatureErr)
	end
	if creature.ownerUserId ~= player.UserId then
		return false, "creature owner does not match player"
	end

	local added, addErr = deps.PlayerData.addCreature(profile.Data, creature, deps.Now())
	if not added then
		return false, tostring(addErr)
	end

	self._creatures[creature.id] = {
		player = player,
		profile = profile,
		creature = creature,
	}
	return true, nil
end

function DataService.findCreature(self: Service, creatureId: string): CreatureEntry?
	return self._creatures[creatureId]
end

function DataService.onProfileLoaded(self: Service, callback: (player: any, data: any) -> ())
	table.insert(self._loadedCallbacks, callback)
	for player, profile in pairs(self._profiles) do
		local ok, err = pcall(callback, player, profile.Data)
		if not ok then
			self._deps.Log(string.format("[DataService] loaded callback failed: %s", tostring(err)))
		end
	end
end

return DataService
