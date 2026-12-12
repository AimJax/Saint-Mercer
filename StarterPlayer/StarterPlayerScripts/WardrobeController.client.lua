local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Input = require(script.Parent:WaitForChild("InputController"))
local CharacterState = require(script.Parent:WaitForChild("CharacterState"))
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local database = require(ReplicatedStorage:WaitForChild("ClothingDatabase"))
local remote = ReplicatedStorage:WaitForChild("WardrobeRequest")

local gui = Instance.new("ScreenGui")
gui.Name = "Wardrobe"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local overlay = Instance.new("Frame")
overlay.Size = UDim2.fromScale(1, 1)
overlay.BackgroundTransparency = 1
overlay.Parent = gui

local grey = Color3.fromRGB(48, 52, 59)
local green = Color3.fromRGB(54, 112, 83)
local white = Color3.fromRGB(240, 242, 245)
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

local hint = title:Clone()
hint.Position = UDim2.new(0.5, 0, 1, -38)
hint.Text = "U  /  Close"
hint.TextSize = 13
hint.Font = Enum.Font.GothamMedium
hint.Parent = overlay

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
		slot.Button.TextTransparency = available and 0 or 0.5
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

local function close()
	RunService:UnbindFromRenderStep(renderName)
	openCharacter, openRoot, lastViewport = nil, nil, nil
	gui.Enabled = false
	selected = nil
	list.Visible = false
	if savedCamera then
		local camera = savedCamera.Camera
		if camera == workspace.CurrentCamera then
			camera.FieldOfView = savedCamera.FieldOfView
			camera.CameraSubject = savedCamera.Subject
			camera.CFrame = savedCamera.CFrame
			camera.Focus = savedCamera.Focus
			camera.CameraType = savedCamera.Type
		end
		savedCamera = nil
	end
	refresh()
end

local function canCustomize(character)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return CharacterState.Resolve(humanoid, false, os.clock()) == "Grounded"
end

local function open()
	local character = player.Character
	local camera = workspace.CurrentCamera
	if not character or not character:GetAttribute("WardrobeReady") or not camera or not canCustomize(character) then return end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	openCharacter, openRoot = character, root
	lastViewport = nil
	savedCamera = {
		Camera = camera,
		Type = camera.CameraType,
		Subject = camera.CameraSubject,
		CFrame = camera.CFrame,
		Focus = camera.Focus,
		FieldOfView = camera.FieldOfView,
	}
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 45
	gui.Enabled = true
	refresh()
	RunService:BindToRenderStep(renderName, Enum.RenderPriority.Camera.Value + 1, renderWardrobe)
end

renderWardrobe = function()
	local character = openCharacter
	local camera = workspace.CurrentCamera
	local root = openRoot
	if not gui.Enabled or character ~= player.Character or not root or not root:IsDescendantOf(character) or not savedCamera or camera ~= savedCamera.Camera or not canCustomize(character) then
		close()
		return
	end

	local viewport = camera.ViewportSize
	local center = root.Position + Vector3.new(0, 0.2, 0)
	local distance = math.max(10, 10 * viewport.Y / math.max(viewport.X, 1))
	camera.CFrame = CFrame.lookAt(center + root.CFrame.LookVector * distance, center)
	camera.Focus = CFrame.new(center)

	closeButton.Visible = Input.IsTouch()
	hint.Visible = not Input.IsTouch()
	if viewport ~= lastViewport then
		lastViewport = viewport
		diameter = math.clamp(math.floor((viewport.Y - 112) / 4 - 9), 44, 76)
		spacing = diameter + 9
		radius = math.clamp(viewport.X * 0.18, 85, 220)
		centerX = viewport.X * 0.5
		for _, slot in ipairs(slots) do
			slot.Button.Size = UDim2.fromOffset(diameter, diameter)
			slot.Button.TextSize = diameter < 60 and 10 or 12
		end
	end
	table.clear(positions)

	for _, slot in ipairs(slots) do
		local part = character:FindFirstChild(slot.Part)
		local y = viewport.Y * (0.25 + (slot.Row - 1) * 0.16)
		if part and part:IsA("BasePart") then
			local projected = camera:WorldToViewportPoint(part.Position)
			y = projected.Y
		end
		local side = slot.Side
		local previous = positions[side]
		if previous then y = math.max(y, previous + spacing) end
		local remaining = side == 1 and 4 - slot.Row or 3 - slot.Row
		local maxY = viewport.Y - 48 - diameter / 2 - remaining * spacing
		y = math.max(diameter / 2 + 45, math.min(y, maxY))
		positions[side] = y

		local x = centerX + side * radius
		local position = UDim2.fromOffset(x, y)
		if slot.Button.Position ~= position then slot.Button.Position = position end
	end

	if selected and list.Visible then
		local size = list.AbsoluteSize
		local position = selected.Button.AbsolutePosition + selected.Button.AbsoluteSize / 2
		local x = position.X + selected.Side * (diameter / 2 + size.X / 2 + 12)
		if x - size.X / 2 < 8 or x + size.X / 2 > viewport.X - 8 then
			x = centerX
			position = Vector2.new(x, viewport.Y - size.Y / 2 - 42)
		end
		list.Position = UDim2.fromOffset(
			math.clamp(x, size.X / 2 + 8, math.max(size.X / 2 + 8, viewport.X - size.X / 2 - 8)),
			math.clamp(position.Y, size.Y / 2 + 8, math.max(size.Y / 2 + 8, viewport.Y - size.Y / 2 - 8))
		)
	end
end

Input.WardrobeRequested:Connect(function()
	if gui.Enabled then close() else open() end
end)
closeButton.Activated:Connect(close)

local function bindCharacter(character)
	close()
	if readyConnection then readyConnection:Disconnect() end
	readyConnection = character:GetAttributeChangedSignal("WardrobeReady"):Connect(refresh)
	refresh()
end

player.CharacterRemoving:Connect(function()
	close()
	if readyConnection then readyConnection:Disconnect(); readyConnection = nil end
end)
player.CharacterAdded:Connect(bindCharacter)
if player.Character then bindCharacter(player.Character) end
refresh()
