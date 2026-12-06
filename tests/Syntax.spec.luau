local fs = require("@lune/fs")
local Harness = require("./support/Harness")

local describe, it, expect = Harness.describe, Harness.it, Harness.expect

local function collectLuauFiles(directory, files)
	for _, entry in ipairs(fs.readDir(directory)) do
		local path = directory .. "/" .. entry
		if fs.isDir(path) then
			collectLuauFiles(path, files)
		elseif string.sub(entry, -5) == ".luau" then
			table.insert(files, path)
		end
	end
end

describe("Source syntax", function()
	it("every Luau source file parses", function()
		local files = {}
		collectLuauFiles("src", files)
		expect(#files > 0).toBe(true)

		local failures = {}
		for _, path in ipairs(files) do
			local source = fs.readFile(path)
			local fn, err = loadstring(source, path)
			if fn == nil then
				table.insert(failures, path .. ": " .. tostring(err))
			end
		end

		expect(table.concat(failures, "\n")).toBe("")
	end)
end)
