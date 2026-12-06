local Harness = require("../support/Harness")
local ServiceHarness = require("../support/ServiceHarness")

local Config = require("../../src/shared/Config")
local CreatureData = require("../../src/shared/Domain/CreatureData")
local PlayerData = require("../../src/shared/Domain/PlayerData")
local DevHarness = require("../../src/server/Dev/DevHarness")

local describe, it, expect = Harness.describe, Harness.it, Harness.expect

local function makeConfig(options)
	local config = {}
	for key, value in pairs(Config) do
		config[key] = value
	end
	config.Debug = {
		DevHarness = options.devHarness ~= false,
		CreatePlaceholderCreature = options.createPlaceholder ~= false,
	}
	return config
end

local function makeHarness(options)
	options = options or {}

	local callbacks = {}
	local chronicleLogs = {}
	local messages = {}
	local saves = 0
	local lastData = nil

	local dataService = {
		onProfileLoaded = function(_, callback)
			table.insert(callbacks, callback)
		end,
		save = function(_, _player)
			saves += 1
			return true
		end,
		addCreature = function(_, _player, creature)
			if lastData == nil then
				return false, "player is not loaded"
			end
			return PlayerData.addCreature(lastData, creature, 1000)
		end,
	}

	local chronicleService = {
		log = function(_, creatureId, eventType, details)
			table.insert(chronicleLogs, {
				creatureId = creatureId,
				eventType = eventType,
				details = details,
			})
			return true, nil
		end,
	}

	local deps = {
		Config = makeConfig(options),
		DataService = dataService,
		ChronicleService = chronicleService,
		PlayerData = PlayerData,
		CreatureData = CreatureData,
		GenerateId = function()
			return "generated-id"
		end,
		Now = function()
			return 1000
		end,
		IsStudio = function()
			return options.isStudio ~= false
		end,
		Log = function(message)
			table.insert(messages, message)
		end,
	}

	return {
		deps = deps,
		callbacks = callbacks,
		chronicleLogs = chronicleLogs,
		messages = messages,
		fire = function(player, data)
			lastData = data
			for _, callback in ipairs(callbacks) do
				callback(player, data)
			end
		end,
		saves = function()
			return saves
		end,
	}
end

local function newPlayer()
	return { UserId = 1, Name = "Alice" }
end

local function countKeys(tbl)
	local count = 0
	for _ in pairs(tbl) do
		count += 1
	end
	return count
end

describe("DevHarness", function()
	it("does nothing when the dev harness flag is off", function()
		local h = makeHarness({ devHarness = false })

		DevHarness.start(h.deps)

		expect(#h.callbacks).toBe(0)
	end)

	it("does nothing outside Studio", function()
		local h = makeHarness({ isStudio = false })

		DevHarness.start(h.deps)

		expect(#h.callbacks).toBe(0)
	end)

	it("creates a placeholder creature and logs a session event", function()
		local h = makeHarness()
		DevHarness.start(h.deps)

		local ok, data = PlayerData.new(1, 1000, 1)
		expect(ok).toBe(true)
		h.fire(newPlayer(), data)

		expect(data.activeCreatureId).toBe("generated-id")
		expect(countKeys(data.creatures)).toBe(1)
		local creature = data.creatures["generated-id"]
		expect(creature ~= nil).toBe(true)
		expect(creature.name).toBe("Placeholder")
		expect(creature.stage).toBe("Pet")
		expect(#h.chronicleLogs).toBe(1)
		expect(h.chronicleLogs[1].eventType).toBe("DevSession")
		expect(h.saves()).toBe(1)
		expect(table.concat(h.messages, "\n")).toContain("created placeholder creature")
	end)

	it("reuses an existing creature across sessions", function()
		local h = makeHarness()
		DevHarness.start(h.deps)

		local data = ServiceHarness.newProfile(1, "existing-creature")
		h.fire(newPlayer(), data)

		expect(countKeys(data.creatures)).toBe(1)
		expect(data.creatures["existing-creature"] ~= nil).toBe(true)
		expect(h.chronicleLogs[1].creatureId).toBe("existing-creature")
		expect(h.saves()).toBe(1)
	end)

	it("does not create a creature when creation is disabled", function()
		local h = makeHarness({ createPlaceholder = false })
		DevHarness.start(h.deps)

		local ok, data = PlayerData.new(1, 1000, 1)
		expect(ok).toBe(true)
		h.fire(newPlayer(), data)

		expect(countKeys(data.creatures)).toBe(0)
		expect(#h.chronicleLogs).toBe(0)
		expect(h.saves()).toBe(0)
		expect(table.concat(h.messages, "\n")).toContain("creation is disabled")
	end)
end)
