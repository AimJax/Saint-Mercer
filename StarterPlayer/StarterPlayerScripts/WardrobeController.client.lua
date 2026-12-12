local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Input = require(script.Parent:WaitForChild("InputController"))
local Theme = require(script.Parent:WaitForChild("UITheme"))
local CharacterState = require(script.Parent:WaitForChild("CharacterState"))
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local database = require(ReplicatedStorage:WaitForChild("ClothingDatabase"))
local remote = ReplicatedStorage:WaitForChild("WardrobeRequest")

local gui = Instance.new("ScreenGui")
gui.Name = "SMClothingOverlay"
gui.DisplayOrder = 16
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local overlay = Instance.new("Frame")
overlay.Size = UDim2.fromScale(1, 1)
overlay.BackgroundTransparency = 1
overlay.Parent = gui

local grey = Theme.Button
local green = Theme.Active
local white = Theme.Text
local slots = {
	{Id = "Headwear", Name = "Headwear", Part = "Head", Side = -1, Row = 1},
	{Id = "Facewear", Name = "Facewear", Part = "Head", Side = 1, Row = 1},
	{Id = "Top", Name = "Upper Body", Part = "UpperTorso", Side = -1, Row = 2},
	{Id = "Outerwear", Name = "Outerwear", Part = "UpperTorso", Side = 1, Row = 2},
	{Id = "Bottom", Name = "Lower Body", Part = "LowerTorso", Side = -1, Row = 3},
	{Id = "Hands", Name = "Hands", Part = "LeftHand", Side = 1, Row = 3},
	{Id = "Footwear", Name = "Footwear", Part = "LeftFoot", Side = 1, Row = 4},
}

local function rounded(object, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = object
end

local function button(parent, label)
	local object = Instance.new("TextButton")
	object.BackgroundColor3 = grey
	object.BorderSizePixel = 0
	object.TextColor3 = white
	object.Font = Enum.Font.GothamMedium
	object.TextSize = 13
	object.Text = label
	object.AutoButtonColor = false
	object.Parent = parent
	return object
end

local title = Instance.new("TextLabel")
title.AnchorPoint = Vector2.new(0.5, 0)
title.Position = UDim2.new(0.5, 0, 0, 72)
title.Size = UDim2.fromOffset(240, 30)
title.BackgroundTransparency = 1
title.Text = "WARDROBE"
title.TextColor3 = white
title.TextSize = 20
title.Font = Enum.Font.GothamBold
title.TextStrokeTransparency = 0.65
title.Parent = overlay
title.Visible = false

local hint = title:Clone()
hint.Position = UDim2.new(0.5, 0, 1, -38)
hint.Text = "U  /  Close"
hint.TextSize = 13
hint.Font = Enum.Font.GothamMedium
hint.Parent = overlay
hint.Visible = false

local closeButton = button(overlay, "Close")
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -20, 0, 72)
closeButton.Size = UDim2.fromOffset(88, 48)
rounded(closeButton, UDim.new(0, 10))
closeButton.Visible = false

local list = Instance.new("Frame")
list.AnchorPoint = Vector2.new(0.5, 0.5)
list.Size = UDim2.fromOffset(184, 140)
list.BackgroundColor3 = Color3.fromRGB(25, 27, 32)
list.BorderSizePixel = 0
list.Visible = false
list.Parent = overlay
rounded(list, UDim.new(0, 10))

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 8)
padding.PaddingBottom = UDim.new(0, 8)
padding.PaddingLeft = UDim.new(0, 8)
padding.PaddingRight = UDim.new(0, 8)
padding.Parent = list

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.fromScale(1, 1)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 3
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new()
scroll.Parent = list

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = scroll

local selected
local itemButtons = {}
local lastRequest = -math.huge
local savedCamera
local readyConnection
local renderName = "SaintMercerWardrobe"
local renderWardrobe
local lastViewport
local diameter, spacing, radius, centerX
local positions = {}
local openCharacter, openRoot

local function refresh()
	local character = player.Character
	local ready = character and character:GetAttribute("WardrobeReady") == true
	for _, slot in ipairs(slots) do
		local item = database.GetItem(player:GetAttribute("Clothing_" .. slot.Id) or "")
		local available = database.GetSlot(slot.Id) ~= nil
		local equipped = item and not item.BaseOnly
		slot.Button.BackgroundColor3 = equipped and green or grey
		local icon = slot.Button:FindFirstChild("SMIcon")
		if icon then for _, line in ipairs(icon:GetChildren()) do if line:IsA("Frame") then line.BackgroundTransparency = available and 0 or .65 end end end
		slot.Button.Active = available and ready == true
		slot.Stroke.Color = selected == slot and white or Color3.fromRGB(110, 116, 125)
		slot.Stroke.Transparency = selected == slot and 0 or 0.45
	end
	for id, object in pairs(itemButtons) do
		local item = database.GetItem(id)
		object.BackgroundColor3 = player:GetAttribute("Clothing_" .. item.Slot) == id and green or grey
		object.Active = ready == true
	end
end

local function selectSlot(slot)
	if not database.GetSlot(slot.Id) then return end
	if selected == slot then
		selected = nil
		list.Visible = false
		refresh()
		return
	end
	selected = slot
	for _, object in pairs(itemButtons) do object:Destroy() end
	table.clear(itemButtons)
	local ids = {}
	for id, item in pairs(database.Items) do
		if item.Slot == slot.Id and not item.BaseOnly then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	for index, id in ipairs(ids) do
		local item = database.GetItem(id)
		local object = button(scroll, item.Name)
		object.Size = UDim2.new(1, -4, 0, 44)
		object.LayoutOrder = index
		object.TextWrapped = true
		rounded(object, UDim.new(0, 5))
		itemButtons[id] = object
		object.Activated:Connect(function()
			local character = player.Character
			if not character or not character:GetAttribute("WardrobeReady") then return end
			if os.clock() - lastRequest < 0.85 then return end
			lastRequest = os.clock()
			remote:FireServer("Toggle", slot.Id, id)
		end)
	end
	list.Size = UDim2.fromOffset(184, math.clamp(#ids * 50 + 10, 58, 180))
	scroll.CanvasPosition = Vector2.zero
	list.Visible = true
	refresh()
end

for _, slot in ipairs(slots) do
	local object = button(overlay, slot.Name)
	object.AnchorPoint = Vector2.new(0.5, 0.5)
	Theme.Icon(object, slot.Id)
	object.TextWrapped = true
	rounded(object, UDim.new(1, 0))
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = 1.5
	stroke.Parent = object
	slot.Button = object
	slot.Stroke = stroke
	object.Activated:Connect(function()
		selectSlot(slot)
	end)
	if database.GetSlot(slot.Id) then
		player:GetAttributeChangedSignal("Clothing_" .. slot.Id):Connect(refresh)
	end
end

local playerGui = player:WaitForChild("PlayerGui")
local inventory = playerGui:WaitForChild("SMInventoryUI")
local function sync()
	gui.Enabled = inventory.Enabled
	selected = nil
	list.Visible = false
	refresh()
end
inventory:GetPropertyChangedSignal("Enabled"):Connect(sync)
RunService:BindToRenderStep("SaintMercerClothingOverlay", Enum.RenderPriority.Camera.Value+3, function()
	if not gui.Enabled then return end
	local camera=workspace.CurrentCamera
	local character=player.Character
	if not camera or not character then return end
	local viewport=camera.ViewportSize
	local width=math.max(1,inventory:GetAttribute("PreviewWidth") or viewport.X*.55)
	local center=width*.5
	local diameter=math.clamp(math.min(width*.14,viewport.Y*.105),28,62)
	local radius=math.max(diameter*.65,width*.39)
	local top=viewport.Y*.23
	local gap=math.min(viewport.Y*.15,diameter+20)
	for _,slot in ipairs(slots) do
		slot.Button.Size=UDim2.fromOffset(diameter,diameter)
		slot.Button.Position=UDim2.fromOffset(math.clamp(center+slot.Side*radius,diameter/2+4,math.max(diameter/2+4,width-diameter/2-4)),top+(slot.Row-1)*gap)
	end
	if selected and list.Visible then
		local w=math.min(184,width-12)
		list.Size=UDim2.fromOffset(math.max(60,w),list.Size.Y.Offset)
		list.Position=UDim2.fromOffset(center,math.clamp(viewport.Y*.81,list.AbsoluteSize.Y/2+8,math.max(list.AbsoluteSize.Y/2+8,viewport.Y-list.AbsoluteSize.Y/2-8)))
	end
end)
player.CharacterAdded:Connect(function(character)
	if readyConnection then readyConnection:Disconnect() end
	readyConnection=character:GetAttributeChangedSignal("WardrobeReady"):Connect(refresh)
	refresh()
end)
if player.Character then readyConnection=player.Character:GetAttributeChangedSignal("WardrobeReady"):Connect(refresh) end
sync()
