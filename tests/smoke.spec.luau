local Harness = require("./support/Harness")
local Config = require("../src/shared/Config")
local Hello = require("../src/shared/Hello")
local Types = require("../src/shared/Types")

local describe, it, expect = Harness.describe, Harness.it, Harness.expect

describe("M0 smoke", function()
	it("greets from a realm", function()
		expect(Hello.greet("server")).toBe("[Crownfall] Hello from server")
	end)

	it("has a schema version", function()
		expect(Config.Data.SchemaVersion).toBe(1)
	end)

	it("keeps the store name stable", function()
		expect(Config.Data.StoreName).toBe("Crownfall_PlayerData")
	end)

	it("loads the shared types module", function()
		expect(typeof(Types)).toBe("table")
	end)

	it("marks the dev harness as debug-only", function()
		expect(Config.Debug.DevHarness).toBe(true)
	end)
end)
