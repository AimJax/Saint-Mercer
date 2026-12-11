local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local database = require(ReplicatedStorage:WaitForChild("ClothingDatabase"))
local remote = ReplicatedStorage:WaitForChild("WardrobeRequest")

local gui = Instance.new("ScreenGui")
gui.Name = "Wardrobe"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function makeButton(parent, label, callback)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, 0, 0, 36)
	button.BackgroundColor3 = Color3.fromRGB(48, 52, 59)
	button.TextColor3 = Color3.fromRGB(245, 245, 245)
	button.Font = Enum.Font.GothamMedium
	button.TextSize = 14
	button.Text = label
	button.Parent = parent
	button.Activated:Connect(callback)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = button
	return button
end

local toggle = makeButton(gui, "Wardrobe [U]", function() end)
toggle.Size = UDim2.fromOffset(140, 36)
toggle.AnchorPoint = Vector2.new(1, 1)
toggle.Position = UDim2.new(1, -16, 1, -16)

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(1, 0.5)
panel.Position = UDim2.new(1, -16, 0.5, 0)
panel.Size = UDim2.new(0.85, 0, 0.8, 0)
panel.BackgroundColor3 = Color3.fromRGB(24, 26, 31)
panel.Visible = false
panel.Parent = gui

local constraint = Instance.new("UISizeConstraint")
constraint.MaxSize = Vector2.new(340, 500)
constraint.Parent = panel

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = panel

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 12)
padding.PaddingBottom = UDim.new(0, 12)
padding.PaddingLeft = UDim.new(0, 12)
padding.PaddingRight = UDim.new(0, 12)
padding.Parent = panel

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.fromScale(1, 1)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new()
scroll.Parent = panel

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 7)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = scroll

local function makeLabel(text, height)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -6, 0, height)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(220, 224, 230)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 14
	label.Text = text
	label.Parent = scroll
	return label
end

local function togglePanel()
	panel.Visible = not panel.Visible
end

toggle.Activated:Connect(togglePanel)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.U then
		togglePanel()
	end
end)

local title = makeLabel("WARDROBE", 30)
title.TextSize = 22
local status = makeLabel("Loading character...", 28)
local buttons = {}
local lastRequest = -math.huge

local function request(action, slotName, itemId)
	local character = player.Character
	if not character or not character:GetAttribute("WardrobeReady") then return end
	if os.clock() - lastRequest < 0.85 then return end
	lastRequest = os.clock()
	remote:FireServer(action, slotName, itemId)
end

local function refresh()
	local character = player.Character
	local ready = character and character:GetAttribute("WardrobeReady")
	status.Text = ready and "Select an item to change clothes." or "Loading character..."
	for _, entry in ipairs(buttons) do
		local equipped = player:GetAttribute("Clothing_" .. entry.slot) == entry.id
		entry.button.Text = entry.label .. (equipped and "  [Equipped]" or "")
		entry.button.BackgroundColor3 = equipped and Color3.fromRGB(54, 90, 74) or Color3.fromRGB(48, 52, 59)
	end
end

for _, slotName in ipairs({"Top", "Bottom"}) do
	makeLabel(string.upper(slotName), 24)
	local ids = {}
	for itemId, item in pairs(database.Items) do
		if item.Slot == slotName and not item.BaseOnly then
			table.insert(ids, itemId)
		end
	end
	table.sort(ids)
	for _, itemId in ipairs(ids) do
		local item = database.GetItem(itemId)
		local button = makeButton(scroll, item.Name, function()
			request("Equip", slotName, itemId)
		end)
		table.insert(buttons, {button = button, label = item.Name, slot = slotName, id = itemId})
	end
	local button = makeButton(scroll, "Remove " .. string.lower(slotName), function()
		request("Unequip", slotName)
	end)
	table.insert(buttons, {button = button, label = "Remove " .. string.lower(slotName), slot = slotName, id = database.Slots[slotName].Fallback})
	player:GetAttributeChangedSignal("Clothing_" .. slotName):Connect(refresh)
end

makeButton(scroll, "Reset outfit", function()
	request("Reset")
end)
makeButton(scroll, "Close", togglePanel)

local readyConnection
local function bindCharacter(character)
	if readyConnection then readyConnection:Disconnect() end
	readyConnection = character:GetAttributeChangedSignal("WardrobeReady"):Connect(refresh)
	refresh()
end

player.CharacterAdded:Connect(bindCharacter)
if player.Character then bindCharacter(player.Character) end
refresh()
