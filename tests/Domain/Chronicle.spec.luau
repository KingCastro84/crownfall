local Harness = require("../support/Harness")
local Chronicle = require("../../src/shared/Domain/Chronicle")

local describe, it, expect = Harness.describe, Harness.it, Harness.expect

local function newCreature()
	return {
		chronicle = {},
		nextChronicleId = 1,
	}
end

describe("Chronicle", function()
	it("appends events with increasing ids and timestamps", function()
		local creature = newCreature()

		expect(Chronicle.append(creature, "FirstMealWon", { food = "berries" }, 100)).toBe(true)
		expect(Chronicle.append(creature, "FedUnderFire", nil, 200)).toBe(true)

		expect(#creature.chronicle).toBe(2)
		expect(creature.chronicle[1].id).toBe(1)
		expect(creature.chronicle[1].type).toBe("FirstMealWon")
		expect(creature.chronicle[1].at).toBe(100)
		expect(creature.chronicle[1].details).toEqual({ food = "berries" })
		expect(creature.chronicle[2].id).toBe(2)
		expect(creature.nextChronicleId).toBe(3)
	end)

	it("rejects an empty event type without mutating", function()
		local creature = newCreature()

		expect(Chronicle.append(creature, "", nil, 100)).toBe(false)
		expect(#creature.chronicle).toBe(0)
		expect(creature.nextChronicleId).toBe(1)
	end)

	it("rejects a non-finite timestamp", function()
		local creature = newCreature()

		expect(Chronicle.append(creature, "BadTime", nil, 0 / 0)).toBe(false)
		expect(#creature.chronicle).toBe(0)
	end)

	it("rejects details containing a function", function()
		local creature = newCreature()

		expect(Chronicle.append(creature, "BadDetails", { callback = function() end }, 100)).toBe(false)
		expect(#creature.chronicle).toBe(0)
	end)

	it("rejects details containing NaN", function()
		local creature = newCreature()

		expect(Chronicle.append(creature, "BadNumber", { value = 0 / 0 }, 100)).toBe(false)
	end)

	it("rejects details that mix array and map keys", function()
		local creature = newCreature()

		expect(Chronicle.append(creature, "Mixed", { "first", label = "second" }, 100)).toBe(false)
	end)

	it("enforces the safety cap without dropping history", function()
		local creature = newCreature()
		expect(Chronicle.append(creature, "One", nil, 1)).toBe(true)
		expect(Chronicle.append(creature, "Two", nil, 2)).toBe(true)

		expect(Chronicle.append(creature, "Three", nil, 3, 2)).toBe(false)
		expect(#creature.chronicle).toBe(2)
		expect(creature.nextChronicleId).toBe(3)
	end)

	it("derives the next id from the last event when the counter is missing", function()
		local creature = {
			chronicle = {
				{ id = 7, type = "Existing", at = 10 },
			},
		}

		expect(Chronicle.append(creature, "Next", nil, 20)).toBe(true)
		expect(creature.chronicle[2].id).toBe(8)
		expect(creature.nextChronicleId).toBe(9)
	end)

	it("repairs a stale counter instead of duplicating an id", function()
		local creature = {
			chronicle = {
				{ id = 7, type = "Existing", at = 10 },
			},
			nextChronicleId = 3,
		}

		expect(Chronicle.append(creature, "Next", nil, 20)).toBe(true)
		expect(creature.chronicle[2].id).toBe(8)
		expect(creature.nextChronicleId).toBe(9)
		expect(Chronicle.validate(creature.chronicle)).toBe(true)
	end)

	it("validates a well-formed chronicle", function()
		local creature = newCreature()
		Chronicle.append(creature, "One", { note = "ok" }, 1)
		Chronicle.append(creature, "Two", nil, 2)

		expect(Chronicle.validate(creature.chronicle)).toBe(true)
	end)

	it("rejects out-of-order ids", function()
		local events = {
			{ id = 2, type = "Later", at = 1 },
			{ id = 1, type = "Earlier", at = 2 },
		}

		expect(Chronicle.validate(events)).toBe(false)
	end)

	it("rejects a malformed event", function()
		local events = {
			{ id = 1, type = "", at = 1 },
		}

		expect(Chronicle.validate(events)).toBe(false)
	end)
end)
