local Harness = require("../support/Harness")
local Inventory = require("../../src/shared/Domain/Inventory")
local PlayerData = require("../../src/shared/Domain/PlayerData")

local describe, it, expect = Harness.describe, Harness.it, Harness.expect

local function newPlayer()
	local ok, data = PlayerData.new(1, 1000, 1)
	expect(ok).toBe(true)
	return data
end

local function newCreature(id)
	return {
		id = id,
		ownerUserId = 1,
		name = "Ash",
		personality = "Loyal",
		stage = "Pet",
		level = 1,
		hunger = 100,
		bond = 0,
		growth = 0,
		foodPreference = {},
		injuries = {},
		chronicle = {},
		nextChronicleId = 1,
		createdAt = 1000,
		updatedAt = 1000,
	}
end

describe("PlayerData", function()
	it("creates a clean profile", function()
		local data = newPlayer()

		expect(data.schemaVersion).toBe(1)
		expect(data.ownerUserId).toBe(1)
		expect(data.firstKingdomClaimed).toBe(false)
		expect(data.tutorial.step).toBe(0)
		expect(data.foodInventory).toEqual({})
		expect(data.larder).toEqual({})
		expect(data.creatures).toEqual({})
		expect(data.activeCreatureId).toBeNil()
		expect(PlayerData.validate(data, Inventory.validate)).toBe(true)
	end)

	it("adds a creature and makes it active", function()
		local data = newPlayer()
		local creature = newCreature("creature-1")

		expect(PlayerData.addCreature(data, creature, 1100)).toBe(true)
		expect(PlayerData.getCreature(data, "creature-1")).toBe(creature)
		expect(data.updatedAt).toBe(1100)

		expect(PlayerData.setActiveCreature(data, "creature-1", 1200)).toBe(true)
		expect(data.activeCreatureId).toBe("creature-1")
		expect(data.updatedAt).toBe(1200)
		expect(PlayerData.validate(data, Inventory.validate)).toBe(true)
	end)

	it("rejects a duplicate creature id", function()
		local data = newPlayer()
		PlayerData.addCreature(data, newCreature("creature-1"), 1100)

		expect(PlayerData.addCreature(data, newCreature("creature-1"), 1200)).toBe(false)
	end)

	it("rejects activating an unknown creature", function()
		local data = newPlayer()
		expect(PlayerData.setActiveCreature(data, "missing", 1100)).toBe(false)
	end)

	it("rejects an active creature that is not in the profile", function()
		local data = newPlayer()
		data.activeCreatureId = "missing"
		expect(PlayerData.validate(data, Inventory.validate)).toBe(false)
	end)

	it("rejects a creature key that does not match its id", function()
		local data = newPlayer()
		data.creatures["wrong-key"] = newCreature("creature-1")
		expect(PlayerData.validate(data, Inventory.validate)).toBe(false)
	end)

	it("rejects a malformed inventory", function()
		local data = newPlayer()
		data.foodInventory = {
			{ itemId = "berries", quantity = 0 },
		}
		expect(PlayerData.validate(data, Inventory.validate)).toBe(false)
	end)

	it("rejects malformed tutorial flags", function()
		local data = newPlayer()
		data.tutorial.flags = { intro = "yes" }
		expect(PlayerData.validate(data, Inventory.validate)).toBe(false)
	end)

	it("has no API that deletes a creature", function()
		expect(PlayerData.removeCreature).toBeNil()
	end)
end)
