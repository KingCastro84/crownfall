--!strict

-- Append-only history for a creature. This module is pure: it has no Roblox
-- dependencies, so the same rules run in Studio and in headless tests.

local Chronicle = {}

export type Event = {
	id: number,
	type: string,
	at: number,
	details: { [string]: any }?,
}

export type CreatureLike = {
	chronicle: { Event },
	nextChronicleId: number,
}

local MAX_EVENT_TYPE_LENGTH = 64
local MAX_DETAILS_DEPTH = 4

local function isFiniteNumber(value: any): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function isSerializable(value: any, depth: number): boolean
	local kind = typeof(value)
	if kind == "nil" or kind == "boolean" or kind == "string" then
		return true
	end
	if kind == "number" then
		return isFiniteNumber(value)
	end
	if kind ~= "table" then
		return false
	end
	if depth >= MAX_DETAILS_DEPTH then
		return false
	end

	local hasStringKey = false
	local hasNumberKey = false
	for key, item in pairs(value) do
		local keyKind = typeof(key)
		if keyKind == "string" then
			hasStringKey = true
		elseif keyKind == "number" and key >= 1 and key % 1 == 0 then
			hasNumberKey = true
		else
			return false
		end
		if not isSerializable(item, depth + 1) then
			return false
		end
	end

	-- DataStore tables should be either a map or an array, not a mix.
	return not (hasStringKey and hasNumberKey)
end

function Chronicle.append(
	creature: CreatureLike,
	eventType: string,
	details: { [string]: any }?,
	now: number,
	maxEvents: number?
): (boolean, string?)
	if typeof(creature) ~= "table" or typeof(creature.chronicle) ~= "table" then
		return false, "creature.chronicle must be a table"
	end
	if typeof(eventType) ~= "string" or eventType == "" then
		return false, "eventType must be a non-empty string"
	end
	if #eventType > MAX_EVENT_TYPE_LENGTH then
		return false, string.format("eventType must be at most %d characters", MAX_EVENT_TYPE_LENGTH)
	end
	if not isFiniteNumber(now) then
		return false, "now must be a finite number"
	end
	if details ~= nil then
		if typeof(details) ~= "table" then
			return false, "details must be a table or nil"
		end
		if not isSerializable(details, 0) then
			return false, "details must be DataStore-serializable"
		end
	end
	if maxEvents ~= nil and #creature.chronicle >= maxEvents then
		return false, "chronicle capacity reached"
	end

	-- Ids must strictly increase. A missing or stale counter is repaired from
	-- history rather than trusted, so a bad counter cannot create a duplicate.
	local last = creature.chronicle[#creature.chronicle]
	local lastId = 0
	if last ~= nil and typeof(last.id) == "number" and last.id % 1 == 0 and last.id >= 1 then
		lastId = last.id
	end

	local id = creature.nextChronicleId
	if typeof(id) ~= "number" or id % 1 ~= 0 or id < 1 or id <= lastId then
		id = lastId + 1
	end

	table.insert(creature.chronicle, {
		id = id,
		type = eventType,
		at = now,
		details = details,
	})
	creature.nextChronicleId = id + 1

	return true, nil
end

function Chronicle.validate(events: { Event }): (boolean, string?)
	if typeof(events) ~= "table" then
		return false, "chronicle must be a table"
	end

	local previousId = 0
	for index, event in ipairs(events) do
		if typeof(event) ~= "table" then
			return false, string.format("chronicle[%d] must be a table", index)
		end
		if typeof(event.id) ~= "number" or event.id % 1 ~= 0 or event.id < 1 then
			return false, string.format("chronicle[%d].id must be a positive integer", index)
		end
		if event.id <= previousId then
			return false, "chronicle ids must strictly increase"
		end
		if typeof(event.type) ~= "string" or event.type == "" then
			return false, string.format("chronicle[%d].type must be a non-empty string", index)
		end
		if not isFiniteNumber(event.at) then
			return false, string.format("chronicle[%d].at must be a finite number", index)
		end
		if event.details ~= nil then
			if typeof(event.details) ~= "table" or not isSerializable(event.details, 0) then
				return false, string.format("chronicle[%d].details must be DataStore-serializable", index)
			end
		end
		previousId = event.id
	end

	return true, nil
end

return Chronicle
