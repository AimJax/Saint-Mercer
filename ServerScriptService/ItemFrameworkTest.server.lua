local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local ItemService = require(script.Parent:WaitForChild("ItemService"))
local created = {}
local passed = 0
local function check(condition, label)
	assert(condition, label)
	passed += 1
end
local function create(id, quantity)
	local item = assert(ItemService.Create(id, quantity))
	table.insert(created, item.Id)
	return item
end
local ok, err = pcall(function()
	local first = create("bandage", 5)
	local second = create("bandage", 1)
	check(first.Id ~= second.Id, "Unique IDs")
	check(first.Quantity == 5 and first.Condition == 100, "Default fields")
	check(ItemService.Create("invalid") == nil, "Unknown definition rejected")
	check(ItemService.Create("bandage", 6) == nil, "Stack limit enforced")
	check(ItemService.Create("bandage", 0/0) == nil, "NaN rejected")
	check(ItemService.Create("bandage", 1.5) == nil, "Fraction rejected")
	check(ItemService.Create("flashlight", 2) == nil, "Nonstackable rejected")
	check(math.abs(ItemService.GetWeight(first.Id) - 0.25) < 0.00001, "Stack weight")
	check(not pcall(function() first.Quantity = 99 end), "Immutable snapshot")
	check(ItemService.SetCondition(first.Id, 101) == nil, "Condition limit")
	local worn = ItemService.SetCondition(first.Id, 70)
	check(worn.Condition == 70 and worn.Revision == 2, "Condition and revision")
	local child, remainder = ItemService.Split(first.Id, 2)
	assert(child and remainder, "Split failed")
	table.insert(created, child.Id)
	check(child.Id ~= first.Id and child.Quantity == 2 and remainder.Quantity == 3 and child.Condition == 70, "Split preserves identity and condition")
	check(ItemService.Merge(first.Id, second.Id) == nil, "Condition mismatch rejected")
	local merged, leftover, moved = ItemService.Merge(first.Id, child.Id)
	check(merged.Quantity == 5 and leftover == nil and moved == 2 and ItemService.Get(child.Id) == nil, "Merge conserves quantity and removes consumed stack")
	check(ItemService.Merge(first.Id, first.Id) == nil, "Self merge rejected")
	local a = create("test_ammunition", 115)
	local b = create("test_ammunition", 10)
	local full, remaining, transferred = ItemService.Merge(a.Id, b.Id)
	check(full.Quantity == 120 and remaining.Quantity == 5 and transferred == 5, "Partial merge")
	check(ItemService.Split(a.Id, 120) == nil, "Invalid split rejected")
	check(ItemService.Destroy(second.Id) and ItemService.Get(second.Id) == nil and not ItemService.Destroy(second.Id), "Destroy lifecycle")
end)
for _, id in ipairs(created) do ItemService.Destroy(id) end
if not ok then error("[ItemFramework] FAIL after " .. passed .. " checks: " .. tostring(err)) end
print("[ItemFramework] PASS: " .. passed .. "/18 checks")
