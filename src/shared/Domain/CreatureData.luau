--!strict

-- Creature schema, creation defaults, and the injury cap. Pure module: the
-- caller supplies limits from Config so this file has no tuning values.

local CreatureData = {}

export type Personality = "Fierce" | "Loyal" | "Greedy" | "Timid"
export type Stage = "Pet" | "Beast"

export type FoodPreference = {
	favorite: string?,
	disliked: string?,
}

export type Injury = {
	id: string,
	at: number,
	cause: string?,
}

export type Creature = {
	id: string,
	ownerUserId: number,
	name: string,
	personality: Personality,
	stage: Stage,
	level: number,
	hunger: number,
	bond: number,
	growth: number,
	foodPreference: FoodPreference,
	injuries: { Injury },
	chronicle: { any },
	nextChronicleId: number,
	createdAt: number,
	updatedAt: number,
}

export type Limits = {
	maxHunger: number,
	maxGrowth: number,
	maxInjuries: number,
}

export type NewOptions = {
	id: string,
	ownerUserId: number,
	name: string?,
	personality: string,
	now: number,
	hunger: number?,
	bond: number?,
	growth: number?,
	level: number?,
	foodPreference: FoodPreference?,
}

CreatureData.Personalities = { "Fierce", "Loyal", "Greedy", "Timid" }
CreatureData.Stages = { "Pet", "Beast" }

local function contains<T>(list: { T }, value: T): boolean
	for _, item in list do
		if item == value then
			return true
		end
	end
	return false
end

local function isFiniteNumber(value: any): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function isPositiveInteger(value: any): boolean
	return typeof(value) == "number" and value % 1 == 0 and value >= 1
end

local function isValidName(value: any): boolean
	return typeof(value) == "string" and #value >= 1 and #value <= 32
end

local function validateFoodPreference(preference: any): (boolean, string?)
	if typeof(preference) ~= "table" then
		return false, "foodPreference must be a table"
	end
	if preference.favorite ~= nil and (typeof(preference.favorite) ~= "string" or preference.favorite == "") then
		return false, "foodPreference.favorite must be a non-empty string or nil"
	end
	if preference.disliked ~= nil and (typeof(preference.disliked) ~= "string" or preference.disliked == "") then
		return false, "foodPreference.disliked must be a non-empty string or nil"
	end
	return true, nil
end

local function validateInjuries(injuries: any, maxInjuries: number): (boolean, string?)
	if typeof(injuries) ~= "table" then
		return false, "injuries must be a table"
	end
	if #injuries > maxInjuries then
		return false, string.format("injuries must not exceed %d", maxInjuries)
	end

	local seen: { [string]: boolean } = {}
	for index, injury in ipairs(injuries) do
		if typeof(injury) ~= "table" then
			return false, string.format("injuries[%d] must be a table", index)
		end
		if typeof(injury.id) ~= "string" or injury.id == "" then
			return false, string.format("injuries[%d].id must be a non-empty string", index)
		end
		if seen[injury.id] then
			return false, string.format("injury %s is duplicated", injury.id)
		end
		seen[injury.id] = true
		if not isFiniteNumber(injury.at) then
			return false, string.format("injuries[%d].at must be a finite number", index)
		end
		if injury.cause ~= nil and typeof(injury.cause) ~= "string" then
			return false, string.format("injuries[%d].cause must be a string or nil", index)
		end
	end

	return true, nil
end

function CreatureData.new(options: NewOptions): (boolean, Creature?, string?)
	if typeof(options) ~= "table" then
		return false, nil, "options must be a table"
	end
	if typeof(options.id) ~= "string" or options.id == "" then
		return false, nil, "id must be a non-empty string"
	end
	if not isPositiveInteger(options.ownerUserId) then
		return false, nil, "ownerUserId must be a positive integer"
	end
	if not contains(CreatureData.Personalities, options.personality) then
		return false, nil, "personality is not valid"
	end
	if not isFiniteNumber(options.now) then
		return false, nil, "now must be a finite number"
	end

	local name = options.name or "Unnamed"
	if not isValidName(name) then
		return false, nil, "name must be 1-32 characters"
	end

	if options.level ~= nil and not isPositiveInteger(options.level) then
		return false, nil, "level must be a positive integer"
	end
	if options.hunger ~= nil and not isFiniteNumber(options.hunger) then
		return false, nil, "hunger must be a finite number"
	end
	if options.bond ~= nil and (not isFiniteNumber(options.bond) or options.bond < 0) then
		return false, nil, "bond must be a non-negative number"
	end
	if options.growth ~= nil and not isFiniteNumber(options.growth) then
		return false, nil, "growth must be a finite number"
	end

	local preference: FoodPreference = {}
	if options.foodPreference ~= nil then
		local preferenceOk, preferenceErr = validateFoodPreference(options.foodPreference)
		if not preferenceOk then
			return false, nil, preferenceErr
		end
		preference.favorite = options.foodPreference.favorite
		preference.disliked = options.foodPreference.disliked
	end

	local creature: Creature = {
		id = options.id,
		ownerUserId = options.ownerUserId,
		name = name,
		personality = options.personality :: Personality,
		stage = "Pet",
		level = options.level or 1,
		hunger = options.hunger or 100,
		bond = options.bond or 0,
		growth = options.growth or 0,
		foodPreference = preference,
		injuries = {},
		chronicle = {},
		nextChronicleId = 1,
		createdAt = options.now,
		updatedAt = options.now,
	}

	return true, creature, nil
end

function CreatureData.validate(creature: any, limits: Limits): (boolean, string?)
	if typeof(creature) ~= "table" then
		return false, "creature must be a table"
	end
	if typeof(creature.id) ~= "string" or creature.id == "" then
		return false, "id must be a non-empty string"
	end
	if not isPositiveInteger(creature.ownerUserId) then
		return false, "ownerUserId must be a positive integer"
	end
	if not isValidName(creature.name) then
		return false, "name must be 1-32 characters"
	end
	if not contains(CreatureData.Personalities, creature.personality) then
		return false, "personality is not valid"
	end
	if not contains(CreatureData.Stages, creature.stage) then
		return false, "stage is not valid"
	end
	if not isPositiveInteger(creature.level) then
		return false, "level must be a positive integer"
	end
	if not isFiniteNumber(creature.hunger) or creature.hunger < 0 or creature.hunger > limits.maxHunger then
		return false, string.format("hunger must be between 0 and %d", limits.maxHunger)
	end
	if not isFiniteNumber(creature.bond) or creature.bond < 0 then
		return false, "bond must be a non-negative number"
	end
	if not isFiniteNumber(creature.growth) or creature.growth < 0 or creature.growth > limits.maxGrowth then
		return false, string.format("growth must be between 0 and %d", limits.maxGrowth)
	end

	local preferenceOk, preferenceErr = validateFoodPreference(creature.foodPreference)
	if not preferenceOk then
		return false, preferenceErr
	end

	local injuriesOk, injuriesErr = validateInjuries(creature.injuries, limits.maxInjuries)
	if not injuriesOk then
		return false, injuriesErr
	end

	if typeof(creature.chronicle) ~= "table" then
		return false, "chronicle must be a table"
	end
	if not isPositiveInteger(creature.nextChronicleId) then
		return false, "nextChronicleId must be a positive integer"
	end
	if not isFiniteNumber(creature.createdAt) then
		return false, "createdAt must be a finite number"
	end
	if not isFiniteNumber(creature.updatedAt) then
		return false, "updatedAt must be a finite number"
	end

	return true, nil
end

function CreatureData.hasInjury(creature: Creature, injuryId: string): boolean
	for _, injury in creature.injuries do
		if injury.id == injuryId then
			return true
		end
	end
	return false
end

function CreatureData.addInjury(
	creature: Creature,
	injuryId: string,
	now: number,
	cause: string?,
	maxInjuries: number
): (boolean, string?)
	if typeof(creature) ~= "table" or typeof(creature.injuries) ~= "table" then
		return false, "creature.injuries must be a table"
	end
	if typeof(injuryId) ~= "string" or injuryId == "" then
		return false, "injuryId must be a non-empty string"
	end
	if not isFiniteNumber(now) then
		return false, "now must be a finite number"
	end
	if cause ~= nil and typeof(cause) ~= "string" then
		return false, "cause must be a string or nil"
	end
	if #creature.injuries >= maxInjuries then
		return false, "injury limit reached"
	end
	if CreatureData.hasInjury(creature, injuryId) then
		return false, "injury already present"
	end

	table.insert(creature.injuries, {
		id = injuryId,
		at = now,
		cause = cause,
	})
	creature.updatedAt = now

	return true, nil
end

function CreatureData.removeInjury(creature: Creature, injuryId: string, now: number): (boolean, string?)
	if typeof(creature) ~= "table" or typeof(creature.injuries) ~= "table" then
		return false, "creature.injuries must be a table"
	end
	if not isFiniteNumber(now) then
		return false, "now must be a finite number"
	end

	for index, injury in creature.injuries do
		if injury.id == injuryId then
			table.remove(creature.injuries, index)
			creature.updatedAt = now
			return true, nil
		end
	end

	return false, "injury not found"
end

return CreatureData
