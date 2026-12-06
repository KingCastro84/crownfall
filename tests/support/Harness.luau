--!strict

-- Minimal test harness. Kept in-repo so tests have no dependency beyond Lune.
-- Usage:
--   local Harness = require("../support/Harness")
--   local describe, it, expect = Harness.describe, Harness.it, Harness.expect

local Harness = {}

type TestFn = () -> ()
type TestCase = { name: string, fn: TestFn }
type Suite = { name: string, tests: { TestCase } }

local suites: { Suite } = {}
local currentSuite: Suite? = nil

local function formatValue(value: any): string
	if typeof(value) == "string" then
		return string.format("%q", value)
	end
	if typeof(value) == "table" then
		local parts: { string } = {}
		local count = 0
		for key, item in pairs(value) do
			count += 1
			if count > 8 then
				table.insert(parts, "...")
				break
			end
			table.insert(parts, string.format("%s = %s", tostring(key), formatValue(item)))
		end
		return "{ " .. table.concat(parts, ", ") .. " }"
	end
	return tostring(value)
end

local function deepEqual(a: any, b: any, seen: { [any]: any }?): boolean
	if a == b then
		return true
	end
	if typeof(a) ~= "table" or typeof(b) ~= "table" then
		return false
	end

	seen = seen or {}
	if seen[a] ~= nil then
		return seen[a] == b
	end
	seen[a] = b

	local countA, countB = 0, 0
	for key, item in pairs(a) do
		countA += 1
		if not deepEqual(item, b[key], seen) then
			return false
		end
	end
	for _ in pairs(b) do
		countB += 1
	end
	return countA == countB
end

function Harness.describe(name: string, fn: TestFn)
	local suite: Suite = { name = name, tests = {} }
	table.insert(suites, suite)

	local previous = currentSuite
	currentSuite = suite
	local ok, err = pcall(fn)
	currentSuite = previous

	if not ok then
		table.insert(suite.tests, {
			name = "<suite failed to register>",
			fn = function()
				error(err, 0)
			end,
		})
	end
end

function Harness.it(name: string, fn: TestFn)
	local suite = currentSuite
	if not suite then
		error("it() must be called inside describe()", 2)
	end
	table.insert(suite.tests, { name = name, fn = fn })
end

function Harness.expect(value: any): any
	local api: any = {}

	function api.toBe(expected: any)
		if value ~= expected then
			error(string.format("expected %s, got %s", formatValue(expected), formatValue(value)), 2)
		end
	end

	function api.toEqual(expected: any)
		if not deepEqual(value, expected) then
			error(string.format("expected %s, got %s", formatValue(expected), formatValue(value)), 2)
		end
	end

	function api.toBeTruthy()
		if not value then
			error(string.format("expected a truthy value, got %s", formatValue(value)), 2)
		end
	end

	function api.toBeFalsy()
		if value then
			error(string.format("expected a falsy value, got %s", formatValue(value)), 2)
		end
	end

	function api.toBeNil()
		if value ~= nil then
			error(string.format("expected nil, got %s", formatValue(value)), 2)
		end
	end

	function api.toContain(expected: any)
		if typeof(value) == "string" and typeof(expected) == "string" then
			if string.find(value, expected, 1, true) == nil then
				error(string.format("expected %s to contain %s", formatValue(value), formatValue(expected)), 2)
			end
			return
		end
		if typeof(value) == "table" then
			for _, item in pairs(value) do
				if deepEqual(item, expected) then
					return
				end
			end
			error(string.format("expected %s to contain %s", formatValue(value), formatValue(expected)), 2)
		end
		error(string.format("toContain cannot inspect %s", formatValue(value)), 2)
	end

	return api
end

function Harness.run(): number
	local passed, failed = 0, 0

	for _, suite in suites do
		print("")
		print(suite.name)
		for _, test in suite.tests do
			local ok, err = pcall(test.fn)
			if ok then
				passed += 1
				print(string.format("  PASS  %s", test.name))
			else
				failed += 1
				print(string.format("  FAIL  %s", test.name))
				print(string.format("        %s", tostring(err)))
			end
		end
	end

	print("")
	print(string.format("%d passed, %d failed", passed, failed))
	return failed
end

return Harness
