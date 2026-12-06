local Harness = require("../support/Harness")
local ServiceHarness = require("../support/ServiceHarness")

local Config = require("../../src/shared/Config")
local CreatureData = require("../../src/shared/Domain/CreatureData")
local Inventory = require("../../src/shared/Domain/Inventory")

local describe, it, expect = Harness.describe, Harness.it, Harness.expect

describe("DataService", function()
	it("creates a new profile for a first-time player", function()
		local h = ServiceHarness.new()
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")

		expect(h.service:isLoaded(player)).toBe(true)
		local data = h.service:getData(player)
		expect(data.ownerUserId).toBe(1)
		expect(data.schemaVersion).toBe(Config.Data.SchemaVersion)
		expect(data.firstKingdomClaimed).toBe(false)
		expect(data.creatures).toEqual({})
		expect(#h.kicks).toBe(0)
	end)

	it("loads players who are already in the game when the service starts", function()
		local h = ServiceHarness.new()
		local player = h.players:addPlayer(1, "Alice")
		expect(h.service:isLoaded(player)).toBe(false)

		h.service:start()

		expect(h.service:isLoaded(player)).toBe(true)
	end)

	it("loads an existing profile and indexes its creatures", function()
		local h = ServiceHarness.new()
		h.store.existing["1"] = ServiceHarness.newProfile(1, "creature-1")
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")

		expect(h.service:isLoaded(player)).toBe(true)
		local entry = h.service:findCreature("creature-1")
		expect(entry ~= nil).toBe(true)
		expect(entry.player).toBe(player)
		expect(entry.creature.name).toBe("Ash")
		expect(entry.creature.stage).toBe("Pet")
	end)

	it("retries a failed load and succeeds", function()
		local h = ServiceHarness.new()
		h.store.failuresBeforeSuccess = 2
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")

		expect(h.store.startCount).toBe(3)
		expect(#h.waits).toBe(2)
		expect(h.service:isLoaded(player)).toBe(true)
		expect(#h.kicks).toBe(0)
	end)

	it("kicks when every load attempt fails", function()
		local h = ServiceHarness.new()
		h.store.alwaysFail = true
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")

		expect(h.store.startCount).toBe(Config.Data.LoadAttempts)
		expect(h.service:isLoaded(player)).toBe(false)
		expect(#h.kicks).toBe(1)
		expect(h.kicks[1].message).toBe(Config.Data.LoadFailedMessage)

		-- Each failure is logged, so a blocked DataStore is visible in Output.
		local failureLogs = 0
		for _, message in ipairs(h.logs) do
			if string.find(message, "load attempt", 1, true) ~= nil then
				failureLogs += 1
			end
		end
		expect(failureLogs).toBe(Config.Data.LoadAttempts)
	end)

	it("does not kick a player who leaves during load", function()
		local h
		h = ServiceHarness.new({
			onWait = function()
				-- The player is already in the list before PlayerAdded fires.
				h.players:removePlayer(h.players:GetPlayers()[1])
			end,
		})
		h.store.failuresBeforeSuccess = 5
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")

		expect(h.service:isLoaded(player)).toBe(false)
		expect(#h.kicks).toBe(0)
		expect(h.store.startCount).toBe(2)
	end)

	it("ignores a duplicate load for the same player", function()
		local h = ServiceHarness.new()
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")
		h.service:_loadPlayer(player)

		expect(h.store.startCount).toBe(1)
		expect(h.service:isLoaded(player)).toBe(true)
	end)

	it("unloads and saves on PlayerRemoving", function()
		local h = ServiceHarness.new()
		h.store.existing["1"] = ServiceHarness.newProfile(1, "creature-1")
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")
		local profile = h.service:getProfile(player)
		h.players:removePlayer(player)

		expect(h.service:isLoaded(player)).toBe(false)
		expect(h.service:findCreature("creature-1")).toBeNil()
		expect(profile.endSessionCount).toBe(1)
		expect(profile.savedData.creatures["creature-1"].name).toBe("Ash")
	end)

	it("preserves and kicks on a newer schema", function()
		local h = ServiceHarness.new()
		local newerVersion = Config.Data.SchemaVersion + 1
		h.store.existing["1"] = { schemaVersion = newerVersion }
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")

		expect(h.service:isLoaded(player)).toBe(false)
		expect(#h.kicks).toBe(1)
		expect(h.kicks[1].message).toBe(Config.Data.CorruptDataMessage)

		local profile = h.store:lastProfile()
		expect(profile.endSessionCount).toBe(1)
		expect(profile.savedData.schemaVersion).toBe(newerVersion)
	end)

	it("preserves and kicks on corrupt data", function()
		local h = ServiceHarness.new()
		local corrupt = ServiceHarness.newProfile(1, nil)
		corrupt.foodInventory = "not a list"
		h.store.existing["1"] = corrupt
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")

		expect(h.service:isLoaded(player)).toBe(false)
		expect(#h.kicks).toBe(1)
		expect(h.kicks[1].message).toBe(Config.Data.CorruptDataMessage)

		local profile = h.store:lastProfile()
		expect(profile.savedData.foodInventory).toBe("not a list")
	end)

	it("preserves and kicks on a corrupt creature", function()
		local h = ServiceHarness.new()
		local corrupt = ServiceHarness.newProfile(1, "creature-1")
		corrupt.creatures["creature-1"].injuries = {
			{ id = "A", at = 1 },
			{ id = "B", at = 2 },
			{ id = "C", at = 3 },
		}
		h.store.existing["1"] = corrupt
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")

		expect(h.service:isLoaded(player)).toBe(false)
		expect(h.kicks[1].message).toBe(Config.Data.CorruptDataMessage)

		local profile = h.store:lastProfile()
		expect(#profile.savedData.creatures["creature-1"].injuries).toBe(3)
	end)

	it("preserves and kicks on a corrupt chronicle", function()
		local h = ServiceHarness.new()
		local corrupt = ServiceHarness.newProfile(1, "creature-1")
		corrupt.creatures["creature-1"].chronicle = {
			{ id = 2, type = "Later", at = 1 },
			{ id = 1, type = "Earlier", at = 2 },
		}
		corrupt.creatures["creature-1"].nextChronicleId = 3
		h.store.existing["1"] = corrupt
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")

		expect(h.service:isLoaded(player)).toBe(false)
		expect(h.kicks[1].message).toBe(Config.Data.CorruptDataMessage)

		local profile = h.store:lastProfile()
		expect(#profile.savedData.creatures["creature-1"].chronicle).toBe(2)
	end)

	it("kicks on an owner mismatch", function()
		local h = ServiceHarness.new()
		h.store.existing["1"] = ServiceHarness.newProfile(999, nil)
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")

		expect(h.service:isLoaded(player)).toBe(false)
		expect(#h.kicks).toBe(1)
		expect(h.kicks[1].message).toBe(Config.Data.CorruptDataMessage)
	end)

	it("kicks when the session ends while the player is online", function()
		local h = ServiceHarness.new()
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")
		local profile = h.service:getProfile(player)
		profile:EndSession()

		expect(h.service:isLoaded(player)).toBe(false)
		expect(#h.kicks).toBe(1)
		expect(h.kicks[1].message).toBe(Config.Data.SessionLostMessage)
	end)

	it("saves every loaded profile on BindToClose", function()
		local h = ServiceHarness.new()
		h.service:start()

		local alice = h.players:addPlayer(1, "Alice")
		local bob = h.players:addPlayer(2, "Bob")
		expect(#h.bindToCloseCallbacks).toBe(1)

		h.bindToCloseCallbacks[1]()

		expect(h.service:isLoaded(alice)).toBe(false)
		expect(h.service:isLoaded(bob)).toBe(false)
		expect(#h.store.profiles).toBe(2)
		for _, profile in ipairs(h.store.profiles) do
			expect(profile.endSessionCount).toBe(1)
			expect(profile.saveCount).toBe(1)
		end
	end)

	it("save() persists changes and rejects unknown players", function()
		local h = ServiceHarness.new()
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")
		local profile = h.service:getProfile(player)
		Inventory.add(h.service:getData(player).foodInventory, "berries", 3, Config.Inventory.CarrySlots)

		expect(h.service:save(player)).toBe(true)
		expect(profile.saveCount).toBe(1)
		expect(Inventory.count(profile.savedData.foodInventory, "berries")).toBe(3)

		expect(h.service:save({ UserId = 99 })).toBe(false)
	end)

	it("fires loaded callbacks for current and future profiles", function()
		local h = ServiceHarness.new()
		local calls = {}
		h.service:onProfileLoaded(function(player, data)
			table.insert(calls, { player = player, userId = data.ownerUserId })
		end)
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")
		expect(#calls).toBe(1)
		expect(calls[1].player).toBe(player)
		expect(calls[1].userId).toBe(1)

		local lateCalls = 0
		h.service:onProfileLoaded(function()
			lateCalls += 1
		end)
		expect(lateCalls).toBe(1)
	end)

	it("survives a loaded callback that throws", function()
		local h = ServiceHarness.new()
		h.service:onProfileLoaded(function()
			error("boom")
		end)
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")

		expect(h.service:isLoaded(player)).toBe(true)
		expect(#h.kicks).toBe(0)
		expect(table.concat(h.logs, "\n")).toContain("loaded callback failed")
	end)

	it("adds a creature and indexes it immediately", function()
		local h = ServiceHarness.new()
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")
		local ok, creature = CreatureData.new({
			id = "new-creature",
			ownerUserId = 1,
			name = "Ash",
			personality = "Loyal",
			now = 1000,
			foodPreference = Config.Creature.FoodPreferenceByPersonality.Loyal,
		})
		expect(ok).toBe(true)

		local added, err = h.service:addCreature(player, creature)

		expect(added).toBe(true)
		expect(err).toBeNil()
		expect(h.service:getData(player).creatures["new-creature"] ~= nil).toBe(true)
		local entry = h.service:findCreature("new-creature")
		expect(entry ~= nil).toBe(true)
		expect(entry.player).toBe(player)
		expect(entry.creature).toBe(creature)
	end)

	it("rejects a creature for a player who is not loaded", function()
		local h = ServiceHarness.new()
		local player = h.players:addPlayer(1, "Alice")
		local _, creature = CreatureData.new({
			id = "new-creature",
			ownerUserId = 1,
			name = "Ash",
			personality = "Loyal",
			now = 1000,
			foodPreference = Config.Creature.FoodPreferenceByPersonality.Loyal,
		})

		local added, err = h.service:addCreature(player, creature)

		expect(added).toBe(false)
		expect(err).toBe("player is not loaded")
	end)

	it("rejects a creature owned by another player", function()
		local h = ServiceHarness.new()
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")
		local _, creature = CreatureData.new({
			id = "new-creature",
			ownerUserId = 999,
			name = "Ash",
			personality = "Loyal",
			now = 1000,
			foodPreference = Config.Creature.FoodPreferenceByPersonality.Loyal,
		})

		local added, err = h.service:addCreature(player, creature)

		expect(added).toBe(false)
		expect(err).toBe("creature owner does not match player")
		expect(h.service:findCreature("new-creature")).toBeNil()
	end)

	it("rejects a duplicate creature id", function()
		local h = ServiceHarness.new()
		h.store.existing["1"] = ServiceHarness.newProfile(1, "creature-1")
		h.service:start()

		local player = h.players:addPlayer(1, "Alice")
		local _, duplicate = CreatureData.new({
			id = "creature-1",
			ownerUserId = 1,
			name = "Impostor",
			personality = "Loyal",
			now = 1000,
			foodPreference = Config.Creature.FoodPreferenceByPersonality.Loyal,
		})

		local added, err = h.service:addCreature(player, duplicate)

		expect(added).toBe(false)
		expect(err).toBe("creature id already exists")
		expect(h.service:findCreature("creature-1").creature.name).toBe("Ash")
	end)
end)
