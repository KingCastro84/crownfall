--!strict

-- Schema migrations. Version numbers only ever increase. A migration may
-- mutate the data in place or return a replacement table.

local Migrations = {}

export type Migration = (data: any) -> any
export type Registry = { [number]: Migration }

function Migrations.migrate(data: any, targetVersion: number, registry: Registry): (boolean, any?, string?)
	if typeof(data) ~= "table" then
		return false, nil, "data must be a table"
	end
	if typeof(targetVersion) ~= "number" or targetVersion % 1 ~= 0 or targetVersion < 1 then
		return false, nil, "targetVersion must be a positive integer"
	end

	local version = data.schemaVersion
	if typeof(version) ~= "number" or version % 1 ~= 0 or version < 1 then
		return false, nil, "schemaVersion is missing or invalid"
	end
	if version > targetVersion then
		return false, nil, string.format("save schema v%d is newer than this build (v%d)", version, targetVersion)
	end

	while version < targetVersion do
		local nextVersion = version + 1
		local migration = registry[nextVersion]
		if migration == nil then
			return false, nil, string.format("missing migration to v%d", nextVersion)
		end

		local ok, result = pcall(migration, data)
		if not ok then
			return false, nil, string.format("migration to v%d failed: %s", nextVersion, tostring(result))
		end
		if typeof(result) == "table" then
			data = result
		end
		data.schemaVersion = nextVersion
		version = nextVersion
	end

	return true, data, nil
end

-- Populated as schema versions are added. Version 1 is the initial shape.
Migrations.Registry = {} :: Registry

return Migrations
