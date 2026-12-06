local Harness = require("../support/Harness")
local CreatureData = require("../../src/shared/Domain/CreatureData")

local describe, it, expect = Harness.describe, Harness.it, Harness.expect

local LIMITS = {
	maxHunger = 100,
	maxGrowth = 100,
	maxInjuries = 2,
}

local function newCreature(overrides)
	local options = {
		id = "creature-1",
		ownerUserId = 1,
		name = "Ash",
		personality = "Loyal",
		now = 1000,
		hunger = 100,
		bond = 0,
		growth = 0,
		level = 1,
	}
	for key, value in overrides or {} do
		options[key] = value
	end

	local ok, creature = CreatureData.new(options)
	expect(ok).toBe(true)
	return creature
end

describe("CreatureData", function()
	it("creates a pet with the expected defaults", function()
		local creature = newCreature()

		expect(creature.stage).toBe("Pet")
		expect(creature.level).toBe(1)
		expect(creature.hunger).toBe(100)
		expect(creature.bond).toBe(0)
		expect(creature.growth).toBe(0)
		expect(creature.injuries).toEqual({})
		expect(creature.chronicle).toEqual({})
		expect(creature.nextChronicleId).toBe(1)
		expect(creature.createdAt).toBe(1000)
		expect(creature.updatedAt).toBe(1000)
		expect(CreatureData.validate(creature, LIMITS)).toBe(true)
	end)

	it("rejects an invalid personality", function()
		local ok = CreatureData.new({
			id = "creature-1",
			ownerUserId = 1,
			personality = "Sleepy",
			now = 1000,
		})
		expect(ok).toBe(false)
	end)

	it("rejects an empty id", function()
		local ok = CreatureData.new({
			id = "",
			ownerUserId = 1,
			personality = "Loyal",
			now = 1000,
		})
		expect(ok).toBe(false)
	end)

	it("copies the food preference instead of aliasing it", function()
		local preference = { favorite = "Meat" }
		local creature = newCreature({ foodPreference = preference })

		preference.favorite = "Plant"
		expect(creature.foodPreference.favorite).toBe("Meat")
	end)

	it("rejects out-of-range hunger and growth", function()
		local creature = newCreature()
		creature.hunger = 101
		expect(CreatureData.validate(creature, LIMITS)).toBe(false)

		creature.hunger = 50
		creature.growth = -1
		expect(CreatureData.validate(creature, LIMITS)).toBe(false)
	end)

	it("rejects an invalid stage or level", function()
		local creature = newCreature()
		creature.stage = "Egg"
		expect(CreatureData.validate(creature, LIMITS)).toBe(false)

		creature.stage = "Pet"
		creature.level = 0
		expect(CreatureData.validate(creature, LIMITS)).toBe(false)
	end)

	it("enforces the two-injury cap", function()
		local creature = newCreature()

		expect(CreatureData.addInjury(creature, "FracturedClaw", 2000, "heavy bite", 2)).toBe(true)
		expect(CreatureData.addInjury(creature, "BrokenHorn", 2001, "charge", 2)).toBe(true)
		expect(CreatureData.addInjury(creature, "DamagedWing", 2002, "slam", 2)).toBe(false)

		expect(#creature.injuries).toBe(2)
		expect(creature.updatedAt).toBe(2001)
	end)

	it("rejects a duplicate injury", function()
		local creature = newCreature()

		expect(CreatureData.addInjury(creature, "FracturedClaw", 2000, nil, 2)).toBe(true)
		expect(CreatureData.addInjury(creature, "FracturedClaw", 2001, nil, 2)).toBe(false)
		expect(#creature.injuries).toBe(1)
	end)

	it("heals an injury and rejects an unknown one", function()
		local creature = newCreature()
		CreatureData.addInjury(creature, "FracturedClaw", 2000, nil, 2)

		expect(CreatureData.removeInjury(creature, "BrokenHorn", 3000)).toBe(false)
		expect(CreatureData.removeInjury(creature, "FracturedClaw", 3000)).toBe(true)
		expect(#creature.injuries).toBe(0)
		expect(creature.updatedAt).toBe(3000)
	end)

	it("rejects a saved creature with more than two injuries", function()
		local creature = newCreature()
		creature.injuries = {
			{ id = "A", at = 1 },
			{ id = "B", at = 2 },
			{ id = "C", at = 3 },
		}

		expect(CreatureData.validate(creature, LIMITS)).toBe(false)
	end)

	it("rejects duplicate injuries in saved data", function()
		local creature = newCreature()
		creature.injuries = {
			{ id = "A", at = 1 },
			{ id = "A", at = 2 },
		}

		expect(CreatureData.validate(creature, LIMITS)).toBe(false)
	end)
end)
