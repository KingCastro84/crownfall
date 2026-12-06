--!strict

-- The single entry point for writing Chronicle entries. Gameplay code calls
-- log(creatureId, eventType, details); the service finds the loaded creature
-- and appends through the pure Chronicle rules.
--
-- This does not save by itself. Callers that complete a meaningful milestone
-- (meal, injury, hunt result, evolution) should also call DataService:save().

local ChronicleService = {}
ChronicleService.__index = ChronicleService

export type Dependencies = {
	DataService: any,
	Chronicle: any,
	Now: () -> number,
	MaxEvents: number,
	Log: (message: string, ...any) -> (),
}

export type Service = {
	_deps: Dependencies,
	log: (self: Service, creatureId: string, eventType: string, details: { [string]: any }?) -> (boolean, string?),
}

function ChronicleService.new(dependencies: Dependencies): Service
	local self = setmetatable({}, ChronicleService) :: any
	self._deps = dependencies
	return self
end

function ChronicleService.log(
	self: Service,
	creatureId: string,
	eventType: string,
	details: { [string]: any }?
): (boolean, string?)
	if typeof(creatureId) ~= "string" or creatureId == "" then
		return false, "creatureId must be a non-empty string"
	end

	local entry = self._deps.DataService:findCreature(creatureId)
	if entry == nil then
		return false, "creature not found"
	end

	local ok, err = self._deps.Chronicle.append(entry.creature, eventType, details, self._deps.Now(), self._deps.MaxEvents)
	if not ok then
		self._deps.Log(string.format("[ChronicleService] failed for %s: %s", creatureId, tostring(err)))
		return false, err
	end

	return true, nil
end

return ChronicleService
