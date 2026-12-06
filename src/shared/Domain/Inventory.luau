--!strict

-- Carry-limited food inventory and Sanctuary larder. Stacks are canonical:
-- one stack per itemId, positive integer quantities. Pure module.

local Inventory = {}

export type Stack = {
	itemId: string,
	quantity: number,
}

local function isPositiveInteger(value: any): boolean
	return typeof(value) == "number" and value % 1 == 0 and value >= 1
end

local function findIndex(stacks: { Stack }, itemId: string): number?
	for index, stack in ipairs(stacks) do
		if stack.itemId == itemId then
			return index
		end
	end
	return nil
end

function Inventory.count(stacks: { Stack }, itemId: string): number
	local index = findIndex(stacks, itemId)
	if index == nil then
		return 0
	end
	return stacks[index].quantity
end

function Inventory.totalItems(stacks: { Stack }): number
	local total = 0
	for _, stack in ipairs(stacks) do
		total += stack.quantity
	end
	return total
end

function Inventory.add(stacks: { Stack }, itemId: string, quantity: number, capacity: number): (boolean, string?)
	if typeof(stacks) ~= "table" then
		return false, "inventory must be a table"
	end
	if typeof(itemId) ~= "string" or itemId == "" then
		return false, "itemId must be a non-empty string"
	end
	if not isPositiveInteger(quantity) then
		return false, "quantity must be a positive integer"
	end
	if not isPositiveInteger(capacity) then
		return false, "capacity must be a positive integer"
	end

	local index = findIndex(stacks, itemId)
	if index ~= nil then
		stacks[index].quantity += quantity
		return true, nil
	end

	if #stacks >= capacity then
		return false, "inventory is full"
	end

	table.insert(stacks, {
		itemId = itemId,
		quantity = quantity,
	})
	return true, nil
end

function Inventory.remove(stacks: { Stack }, itemId: string, quantity: number): (boolean, string?)
	if typeof(stacks) ~= "table" then
		return false, "inventory must be a table"
	end
	if typeof(itemId) ~= "string" or itemId == "" then
		return false, "itemId must be a non-empty string"
	end
	if not isPositiveInteger(quantity) then
		return false, "quantity must be a positive integer"
	end

	local index = findIndex(stacks, itemId)
	if index == nil then
		return false, "item not in inventory"
	end
	if stacks[index].quantity < quantity then
		return false, "not enough of that item"
	end

	stacks[index].quantity -= quantity
	if stacks[index].quantity == 0 then
		table.remove(stacks, index)
	end

	return true, nil
end

function Inventory.validate(stacks: any): (boolean, string?)
	if typeof(stacks) ~= "table" then
		return false, "inventory must be a table"
	end

	local seen: { [string]: boolean } = {}
	for index, stack in ipairs(stacks) do
		if typeof(stack) ~= "table" then
			return false, string.format("stack[%d] must be a table", index)
		end
		if typeof(stack.itemId) ~= "string" or stack.itemId == "" then
			return false, string.format("stack[%d].itemId must be a non-empty string", index)
		end
		if seen[stack.itemId] then
			return false, string.format("item %s has more than one stack", stack.itemId)
		end
		seen[stack.itemId] = true
		if not isPositiveInteger(stack.quantity) then
			return false, string.format("stack[%d].quantity must be a positive integer", index)
		end
	end

	return true, nil
end

return Inventory
