local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Definitions = require(ReplicatedStorage:WaitForChild("ItemDefinitions"))
local ItemService = {}
local items = {}
local function finite(n)
	return type(n) == "number" and n == n and math.abs(n) < math.huge
end
local function snapshot(item)
	return item and table.freeze(table.clone(item)) or nil
end
function ItemService.Create(definitionId, quantity)
	local definition = type(definitionId) == "string" and Definitions[definitionId]
	if not definition then return nil, "UnknownDefinition" end
	if quantity == nil then quantity = 1 end
	if not finite(quantity) or quantity % 1 ~= 0 or quantity < 1 or quantity > definition.MaxStack then return nil, "InvalidQuantity" end
	local id = HttpService:GenerateGUID(false)
	while items[id] do id = HttpService:GenerateGUID(false) end
	local item = {Id = id, DefinitionId = definitionId, Quantity = quantity, Condition = definition.MaxCondition, Revision = 1}
	items[id] = item
	return snapshot(item)
end
-- Magazine state follows the unique inventory item through every transfer.
function ItemService.SetRounds(id,count)
	local item=items[id]
	if item and finite(count) and count>=0 and count%1==0 then item.Rounds=count end
end
function ItemService.Get(id)
	if type(id) ~= "string" then return nil end
	return snapshot(items[id])
end
function ItemService.GetWeight(id)
	local item = ItemService.Get(id)
	if not item then return nil end
	return Definitions[item.DefinitionId].Weight * item.Quantity
end
function ItemService.Consume(id,n)
	local item=items[id]
	if not item or not finite(n) or n%1~=0 or n<1 or n>item.Quantity then return false end
	item.Quantity-=n
	item.Revision+=1
	if item.Quantity==0 then items[id]=nil end
	return true
end
function ItemService.SetCondition(id, condition)
	local item = type(id) == "string" and items[id]
	if not item then return nil, "UnknownItem" end
	if not finite(condition) or condition < 0 or condition > Definitions[item.DefinitionId].MaxCondition then return nil, "InvalidCondition" end
	if item.Condition ~= condition then
		item.Condition = condition
		item.Revision += 1
	end
	return snapshot(item)
end
function ItemService.Split(id, quantity)
	local item = type(id) == "string" and items[id]
	if not item then return nil, "UnknownItem" end
	if not finite(quantity) or quantity % 1 ~= 0 or quantity < 1 or quantity >= item.Quantity then return nil, "InvalidQuantity" end
	local created = ItemService.Create(item.DefinitionId, quantity)
	local child = items[created.Id]
	child.Condition = item.Condition
	item.Quantity -= quantity
	item.Revision += 1
	return snapshot(child), snapshot(item)
end
function ItemService.Merge(targetId, sourceId)
	if type(targetId) ~= "string" or type(sourceId) ~= "string" or targetId == sourceId then return nil, "InvalidItems" end
	local target, source = items[targetId], items[sourceId]
	if not target or not source then return nil, "UnknownItem" end
	if target.DefinitionId ~= source.DefinitionId or target.Condition ~= source.Condition then return nil, "IncompatibleItems" end
	local moved = math.min(source.Quantity, Definitions[target.DefinitionId].MaxStack - target.Quantity)
	if moved <= 0 then return nil, "StackFull" end
	target.Quantity += moved
	target.Revision += 1
	source.Quantity -= moved
	source.Revision += 1
	if source.Quantity == 0 then items[sourceId] = nil end
	return snapshot(target), snapshot(items[sourceId]), moved
end
function ItemService.Destroy(id)
	if type(id) ~= "string" or not items[id] then return false end
	items[id] = nil
	return true
end
return table.freeze(ItemService)
