local Harness = require("../support/Harness")
local ServiceHarness = require("../support/ServiceHarness")

local Config = require("../../src/shared/Config")
local Chronicle = require("../../src/shared/Domain/Chronicle")
local ChronicleService = require("../../src/server/Services/ChronicleService")

local describe, it, expect = Harness.describe, Harness.it, Harness.expect

local function setup(maxEvents)
	local h = ServiceHarness.new()
	h.store.existing["1"] = ServiceHarness.newProfile(1, "creature-1")
	h.service:start()

	local player = h.players:addPlayer(1, "Alice")
	local creature = h.service:findCreature("creature-1").creature

	local chronicleService = ChronicleService.new({
		DataService = h.service,
		Chronicle = Chronicle,
		Now = function()
			return 5000
		end,
		MaxEvents = maxEvents,
		Log = function()
			-- Intentionally quiet; failures are asserted through return values.
		end,
	})

	return h, chronicleService, player, creature
end

describe("ChronicleService", function()
	it("appends an event to a loaded creature", function()
		local _, chronicleService, _, creature = setup(Config.Data.MaxChronicleEvents)

		local ok, err = chronicleService:log("creature-1", "FedUnderFire", { food = "berries" })

		expect(ok).toBe(true)
		expect(err).toBeNil()
		expect(#creature.chronicle).toBe(1)
		expect(creature.chronicle[1].id).toBe(1)
		expect(creature.chronicle[1].type).toBe("FedUnderFire")
		expect(creature.chronicle[1].at).toBe(5000)
		expect(creature.chronicle[1].details).toEqual({ food = "berries" })
		expect(creature.nextChronicleId).toBe(2)
	end)

	it("rejects an unknown creature", function()
		local _, chronicleService = setup(Config.Data.MaxChronicleEvents)

		local ok, err = chronicleService:log("missing", "AnyEvent", nil)

		expect(ok).toBe(false)
		expect(err).toBe("creature not found")
	end)

	it("rejects an empty creature id", function()
		local _, chronicleService = setup(Config.Data.MaxChronicleEvents)

		local ok, err = chronicleService:log("", "AnyEvent", nil)

		expect(ok).toBe(false)
		expect(err).toContain("creatureId")
	end)

	it("enforces the safety cap without dropping history", function()
		local _, chronicleService, _, creature = setup(1)

		expect(chronicleService:log("creature-1", "One", nil)).toBe(true)

		local ok, err = chronicleService:log("creature-1", "Two", nil)

		expect(ok).toBe(false)
		expect(err).toBe("chronicle capacity reached")
		expect(#creature.chronicle).toBe(1)
		expect(creature.chronicle[1].type).toBe("One")
	end)

	it("rejects non-serializable details and leaves the chronicle untouched", function()
		local _, chronicleService, _, creature = setup(Config.Data.MaxChronicleEvents)

		local ok = chronicleService:log("creature-1", "BadDetails", { callback = function() end })

		expect(ok).toBe(false)
		expect(#creature.chronicle).toBe(0)
		expect(creature.nextChronicleId).toBe(1)
	end)
end)
