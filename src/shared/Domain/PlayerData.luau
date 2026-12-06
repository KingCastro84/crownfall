--!strict

-- Player profile schema and container rules. Creature internals are validated
-- separately by CreatureData so this module stays dependency-free.
--
-- There is deliberately no removeCreature API. Pets and beasts are never
-- deleted; if a creature leaves a player it moves, it is not destroyed.

local PlayerData = {}

export type FoodStack = {
	itemId: string,
	quantity: number,
}

export type Tutorial = {
	step: number,
	flags: { [string]: boolean },
}

export type PlayerData = {
	schemaVersion: number,
	ownerUserId: number,
	createdAt: number,
	updatedAt: number,
	firstKingdomClaimed: boolean,
	tutorial: Tutorial,
	foodInventory: { FoodStack },
	larder: { FoodStack },
	creatures: { [string]: any },
	activeCreatureId: string?,
}

export type InventoryValidator = (stacks: any) -> (boolean, string?)

local function isFiniteNumber(value: any): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function isPositiveInteger(value: any): boolean
	return typeof(value) == "number" and value % 1 == 0 and value >= 1
end

local function basicValidateStacks(stacks: any): (boolean, string?)
	if typeof(stacks) ~= "table" then
		return false, "must be a table"
	end
	for index, stack in ipairs(stacks) do
		if typeof(stack) ~= "table" then
			return false, string.format("stack[%d] must be a table", index)
		end
		if typeof(stack.itemId) ~= "string" or stack.itemId == "" then
			return false, string.format("stack[%d].itemId must be a non-empty string", index)
		end
		if not isPositiveInteger(stack.quantity) then
			return false, string.format("stack[%d].quantity must be a positive integer", index)
		end
	end
	return true, nil
end

function PlayerData.new(userId: number, now: number, schemaVersion: number): (boolean, PlayerData?, string?)
	if not isPositiveInteger(userId) then
		return false, nil, "userId must be a positive integer"
	end
	if not isFiniteNumber(now) then
		return false, nil, "now must be a finite number"
	end
	if not isPositiveInteger(schemaVersion) then
		return false, nil, "schemaVersion must be a positive integer"
	end

	local data: PlayerData = {
		schemaVersion = schemaVersion,
		ownerUserId = userId,
		createdAt = now,
		updatedAt = now,
		firstKingdomClaimed = false,
		tutorial = {
			step = 0,
			flags = {},
		},
		foodInventory = {},
		larder = {},
		creatures = {},
		activeCreatureId = nil,
	}

	return true, data, nil
end

function PlayerData.validate(data: any, inventoryValidator: InventoryValidator?): (boolean, string?)
	if typeof(data) ~= "table" then
		return false, "player data must be a table"
	end
	if not isPositiveInteger(data.schemaVersion) then
		return false, "schemaVersion must be a positive integer"
	end
	if not isPositiveInteger(data.ownerUserId) then
		return false, "ownerUserId must be a positive integer"
	end
	if not isFiniteNumber(data.createdAt) then
		return false, "createdAt must be a finite number"
	end
	if not isFiniteNumber(data.updatedAt) then
		return false, "updatedAt must be a finite number"
	end
	if typeof(data.firstKingdomClaimed) ~= "boolean" then
		return false, "firstKingdomClaimed must be a boolean"
	end

	if typeof(data.tutorial) ~= "table" then
		return false, "tutorial must be a table"
	end
	if typeof(data.tutorial.step) ~= "number" or data.tutorial.step % 1 ~= 0 or data.tutorial.step < 0 then
		return false, "tutorial.step must be a non-negative integer"
	end
	if typeof(data.tutorial.flags) ~= "table" then
		return false, "tutorial.flags must be a table"
	end
	for key, value in pairs(data.tutorial.flags) do
		if typeof(key) ~= "string" or typeof(value) ~= "boolean" then
			return false, "tutorial.flags must map strings to booleans"
		end
	end

	local validateStacks = inventoryValidator or basicValidateStacks
	local inventoryOk, inventoryErr = validateStacks(data.foodInventory)
	if not inventoryOk then
		return false, "foodInventory: " .. tostring(inventoryErr)
	end
	local larderOk, larderErr = validateStacks(data.larder)
	if not larderOk then
		return false, "larder: " .. tostring(larderErr)
	end

	if typeof(data.creatures) ~= "table" then
		return false, "creatures must be a table"
	end
	for creatureId, creature in pairs(data.creatures) do
		if typeof(creatureId) ~= "string" or creatureId == "" then
			return false, "creature ids must be non-empty strings"
		end
		if typeof(creature) ~= "table" then
			return false, string.format("creature %s must be a table", creatureId)
		end
		if creature.id ~= creatureId then
			return false, string.format("creature key %s does not match creature.id", creatureId)
		end
	end

	if data.activeCreatureId ~= nil then
		if typeof(data.activeCreatureId) ~= "string" then
			return false, "activeCreatureId must be a string or nil"
		end
		if data.creatures[data.activeCreatureId] == nil then
			return false, "activeCreatureId does not point to a creature"
		end
	end

	return true, nil
end

function PlayerData.addCreature(data: PlayerData, creature: any, now: number): (boolean, string?)
	if typeof(data) ~= "table" or typeof(data.creatures) ~= "table" then
		return false, "player data has no creature table"
	end
	if typeof(creature) ~= "table" then
		return false, "creature must be a table"
	end
	if typeof(creature.id) ~= "string" or creature.id == "" then
		return false, "creature.id must be a non-empty string"
	end
	if data.creatures[creature.id] ~= nil then
		return false, "creature id already exists"
	end
	if not isFiniteNumber(now) then
		return false, "now must be a finite number"
	end

	data.creatures[creature.id] = creature
	data.updatedAt = now
	return true, nil
end

function PlayerData.getCreature(data: PlayerData, creatureId: string): any?
	return data.creatures[creatureId]
end

function PlayerData.setActiveCreature(data: PlayerData, creatureId: string, now: number): (boolean, string?)
	if typeof(data) ~= "table" or typeof(data.creatures) ~= "table" then
		return false, "player data has no creature table"
	end
	if typeof(creatureId) ~= "string" or creatureId == "" then
		return false, "creatureId must be a non-empty string"
	end
	if data.creatures[creatureId] == nil then
		return false, "creature not found"
	end
	if not isFiniteNumber(now) then
		return false, "now must be a finite number"
	end

	data.activeCreatureId = creatureId
	data.updatedAt = now
	return true, nil
end

return PlayerData
