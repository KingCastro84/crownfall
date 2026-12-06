local Harness = require("../support/Harness")
local Migrations = require("../../src/shared/Domain/Migrations")

local describe, it, expect = Harness.describe, Harness.it, Harness.expect

describe("Migrations", function()
	it("passes data that is already at the target version", function()
		local data = { schemaVersion = 1, value = "same" }
		local ok, result = Migrations.migrate(data, 1, {})

		expect(ok).toBe(true)
		expect(result).toBe(data)
		expect(result.value).toBe("same")
	end)

	it("rejects data with no schema version", function()
		local ok = Migrations.migrate({ value = 1 }, 1, {})
		expect(ok).toBe(false)
	end)

	it("rejects data newer than the build", function()
		local ok = Migrations.migrate({ schemaVersion = 3 }, 1, {})
		expect(ok).toBe(false)
	end)

	it("applies a migration chain in order", function()
		local order = {}
		local registry = {
			[2] = function(data)
				table.insert(order, 2)
				data.name = "v2"
			end,
			[3] = function(data)
				table.insert(order, 3)
				data.name = data.name .. "+v3"
			end,
		}

		local data = { schemaVersion = 1 }
		local ok, result = Migrations.migrate(data, 3, registry)

		expect(ok).toBe(true)
		expect(order).toEqual({ 2, 3 })
		expect(result.schemaVersion).toBe(3)
		expect(result.name).toBe("v2+v3")
	end)

	it("uses a replacement table returned by a migration", function()
		local registry = {
			[2] = function()
				return { schemaVersion = 1, replaced = true }
			end,
		}

		local ok, result = Migrations.migrate({ schemaVersion = 1 }, 2, registry)

		expect(ok).toBe(true)
		expect(result.replaced).toBe(true)
		expect(result.schemaVersion).toBe(2)
	end)

	it("fails when a migration is missing", function()
		local ok = Migrations.migrate({ schemaVersion = 1 }, 2, {})
		expect(ok).toBe(false)
	end)

	it("reports a migration that throws", function()
		local registry = {
			[2] = function()
				error("boom")
			end,
		}

		local ok, _, err = Migrations.migrate({ schemaVersion = 1 }, 2, registry)
		expect(ok).toBe(false)
		expect(err).toContain("boom")
	end)
end)
