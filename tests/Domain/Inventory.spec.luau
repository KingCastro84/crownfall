local Harness = require("../support/Harness")
local Inventory = require("../../src/shared/Domain/Inventory")

local describe, it, expect = Harness.describe, Harness.it, Harness.expect

describe("Inventory", function()
	it("adds a new stack and increments an existing one", function()
		local stacks = {}

		expect(Inventory.add(stacks, "berries", 2, 4)).toBe(true)
		expect(Inventory.add(stacks, "berries", 3, 4)).toBe(true)
		expect(Inventory.add(stacks, "roots", 1, 4)).toBe(true)

		expect(#stacks).toBe(2)
		expect(Inventory.count(stacks, "berries")).toBe(5)
		expect(Inventory.count(stacks, "roots")).toBe(1)
		expect(Inventory.totalItems(stacks)).toBe(6)
	end)

	it("rejects a new item when the inventory is full", function()
		local stacks = {}
		Inventory.add(stacks, "berries", 1, 2)
		Inventory.add(stacks, "roots", 1, 2)

		expect(Inventory.add(stacks, "moss", 1, 2)).toBe(false)
		expect(#stacks).toBe(2)
	end)

	it("still allows stacking when the inventory is full", function()
		local stacks = {}
		Inventory.add(stacks, "berries", 1, 2)
		Inventory.add(stacks, "roots", 1, 2)

		expect(Inventory.add(stacks, "berries", 5, 2)).toBe(true)
		expect(Inventory.count(stacks, "berries")).toBe(6)
	end)

	it("rejects non-positive or fractional quantities", function()
		local stacks = {}

		expect(Inventory.add(stacks, "berries", 0, 4)).toBe(false)
		expect(Inventory.add(stacks, "berries", -1, 4)).toBe(false)
		expect(Inventory.add(stacks, "berries", 1.5, 4)).toBe(false)
		expect(#stacks).toBe(0)
	end)

	it("removes a partial stack and deletes an empty stack", function()
		local stacks = {}
		Inventory.add(stacks, "berries", 5, 4)

		expect(Inventory.remove(stacks, "berries", 2)).toBe(true)
		expect(Inventory.count(stacks, "berries")).toBe(3)

		expect(Inventory.remove(stacks, "berries", 3)).toBe(true)
		expect(#stacks).toBe(0)
	end)

	it("does not partially remove when there is not enough", function()
		local stacks = {}
		Inventory.add(stacks, "berries", 2, 4)

		expect(Inventory.remove(stacks, "berries", 3)).toBe(false)
		expect(Inventory.count(stacks, "berries")).toBe(2)
	end)

	it("rejects an item that is not present", function()
		local stacks = {}

		expect(Inventory.remove(stacks, "berries", 1)).toBe(false)
	end)

	it("rejects duplicate stacks in saved data", function()
		local stacks = {
			{ itemId = "berries", quantity = 1 },
			{ itemId = "berries", quantity = 2 },
		}

		expect(Inventory.validate(stacks)).toBe(false)
	end)

	it("rejects a zero quantity in saved data", function()
		local stacks = {
			{ itemId = "berries", quantity = 0 },
		}

		expect(Inventory.validate(stacks)).toBe(false)
	end)

	it("accepts a canonical inventory", function()
		local stacks = {
			{ itemId = "berries", quantity = 2 },
			{ itemId = "roots", quantity = 1 },
		}

		expect(Inventory.validate(stacks)).toBe(true)
	end)
end)
