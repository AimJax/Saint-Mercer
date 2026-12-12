local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Database = require(ReplicatedStorage:WaitForChild("ClothingDatabase"))

local ClothingService = {}
local states = {}

local remote = Instance.new("RemoteEvent")
remote.Name = "WardrobeRequest"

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

local function handleRequest(player, action, slotName, itemId)
	if player.Parent ~= Players then return end
	local state = getState(player)
	local now = os.clock()
	if state.busy or now - state.lastRequest < 0.75 then
		return
	end
	state.lastRequest = now

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or not character:GetAttribute("WardrobeReady") then
		return
	end

	local proposed = table.clone(state.equipped)
	if action == "Reset" then
		for name, slot in pairs(Database.Slots) do
			proposed[name] = slot.Starter
		end
	elseif action == "Equip" or action == "Unequip" or action == "Toggle" then
		if type(slotName) ~= "string" then return end
		local slot = Database.GetSlot(slotName)
		if not slot then return end
		if action == "Equip" or action == "Toggle" then
			if type(itemId) ~= "string" then return end
			local item = Database.GetItem(itemId)
			if not item or item.Slot ~= slotName or item.BaseOnly then return end
			if action == "Toggle" and state.equipped[slotName] == itemId then
				proposed[slotName] = slot.Fallback
			else
				proposed[slotName] = itemId
			end
		else
			proposed[slotName] = slot.Fallback
		end
	else
		return
	end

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
	if ok and player.Character == character and states[player] == state then
		state.equipped = proposed
		publishState(player, state)
	elseif not ok then
		warn("[Wardrobe] Clothing change failed:", err)
	end
	state.busy = false
end

Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)

remote.OnServerEvent:Connect(handleRequest)
remote.Parent = ReplicatedStorage

return ClothingService
