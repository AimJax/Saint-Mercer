local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Database = require(ReplicatedStorage:WaitForChild("ClothingDatabase"))

local ClothingService = {}
local states = {}


local function getState(player)
	if not states[player] then
		local equipped = {}
		for slotName, slot in pairs(Database.Slots) do
			equipped[slotName] = slot.Starter
		end
		states[player] = {equipped = equipped, busy = false, lastRequest = -math.huge}
	end
	return states[player]
end

local function publishState(player, state)
	for slotName, itemId in pairs(state.equipped) do
		player:SetAttribute("Clothing_" .. slotName, itemId)
	end
end

function ClothingService.FillDescription(player, description)
	local state = getState(player)
	for slotName, slot in pairs(Database.Slots) do
		local item = Database.GetItem(state.equipped[slotName]) or Database.GetItem(slot.Fallback)
		description[slot.Property] = item.AssetId
	end
end

function ClothingService.MarkReady(player, character)
	if player.Character == character then
		publishState(player, getState(player))
		character:SetAttribute("WardrobeReady", true)
	end
end

-- Only server inventory code may change appearance. No direct client wardrobe remote.
function ClothingService.ApplyItem(player, slotName, itemId)
	if player.Parent ~= Players then return false end
	local state = getState(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local slot = Database.GetSlot(slotName)
	local item = Database.GetItem(itemId)
	if state.busy or not slot or not item or item.Slot ~= slotName or not humanoid or humanoid.Health <= 0 or not character:GetAttribute("WardrobeReady") then return false end
	local proposed = table.clone(state.equipped)
	proposed[slotName] = itemId
	state.busy = true
	local description
	local ok, err = pcall(function()
		description = humanoid:GetAppliedDescription()
		for name, slot in pairs(Database.Slots) do
			description[slot.Property] = Database.GetItem(proposed[name]).AssetId
		end
		humanoid:ApplyDescriptionAsync(description)
	end)
	if description then description:Destroy() end
	local committed = ok and player.Character == character and states[player] == state
	if committed then
		state.equipped = proposed
		publishState(player, state)
	elseif not ok then
		warn("[Wardrobe] Clothing change failed:", err)
	end
	state.busy = false
	return committed
end

Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)


return ClothingService
