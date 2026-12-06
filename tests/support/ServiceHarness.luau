-- Shared wiring for service tests: real domain modules and Config, fake
-- Roblox boundaries (Players, ProfileStore, BindToClose, Wait, Kick).

local Config = require("../../src/shared/Config")
local Chronicle = require("../../src/shared/Domain/Chronicle")
local CreatureData = require("../../src/shared/Domain/CreatureData")
local Inventory = require("../../src/shared/Domain/Inventory")
local Migrations = require("../../src/shared/Domain/Migrations")
local PlayerData = require("../../src/shared/Domain/PlayerData")
local DataService = require("../../src/server/Services/DataService")

local FakePlayers = require("./FakePlayers")
local FakeProfileStore = require("./FakeProfileStore")

local ServiceHarness = {}

function ServiceHarness.newProfile(userId, creatureId)
	local ok, data = PlayerData.new(userId, 1000, Config.Data.SchemaVersion)
	assert(ok, "could not build test profile")

	if creatureId ~= nil then
		local created, creature = CreatureData.new({
			id = creatureId,
			ownerUserId = userId,
			name = "Ash",
			personality = "Loyal",
			now = 1000,
			foodPreference = Config.Creature.FoodPreferenceByPersonality.Loyal,
		})
		assert(created, "could not build test creature")

		local added = PlayerData.addCreature(data, creature, 1000)
		assert(added, "could not add test creature")

		local activated = PlayerData.setActiveCreature(data, creatureId, 1000)
		assert(activated, "could not activate test creature")
	end

	return data
end

function ServiceHarness.new(options)
	options = options or {}

	local fakePlayers = FakePlayers.new()
	local profileStore = FakeProfileStore.new()
	local kicks = {}
	local logs = {}
	local waits = {}
	local bindToCloseCallbacks = {}
	local now = options.now or 1000

	local service = DataService.new({
		Config = Config,
		ProfileStore = profileStore,
		PlayerData = PlayerData,
		CreatureData = CreatureData,
		Chronicle = Chronicle,
		Inventory = Inventory,
		Migrations = Migrations,
		MigrationRegistry = Migrations.Registry,
		Players = fakePlayers,
		BindToClose = function(callback)
			table.insert(bindToCloseCallbacks, callback)
		end,
		Wait = function(seconds)
			table.insert(waits, seconds)
			if options.onWait ~= nil then
				options.onWait(seconds)
			end
		end,
		Now = function()
			return now
		end,
		GenerateId = function()
			return "generated-id"
		end,
		Log = function(message)
			table.insert(logs, message)
		end,
		Kick = function(player, message)
			table.insert(kicks, { player = player, message = message })
		end,
	})

	return {
		service = service,
		players = fakePlayers,
		profileStore = profileStore,
		store = profileStore.stores[Config.Data.StoreName],
		kicks = kicks,
		logs = logs,
		waits = waits,
		bindToCloseCallbacks = bindToCloseCallbacks,
	}
end

return ServiceHarness
