local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Input = require(script.Parent:WaitForChild("InputController"))
local Theme = require(script.Parent:WaitForChild("UITheme"))
local CharacterState = require(script.Parent:WaitForChild("CharacterState"))
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local database = require(ReplicatedStorage:WaitForChild("ClothingDatabase"))
local playerGui = player:WaitForChild("PlayerGui")
local inventory = playerGui:WaitForChild("SMInventoryUI")
if inventory:GetAttribute("AfterHours") then return end
local slotAction = inventory:WaitForChild("ClothingSlotAction")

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
	{Id = "Backpack", Name = "Backpack", Part = "UpperTorso", Side = -1, Row = 4},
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

local readyConnection

local function refresh()
	local character = player.Character
	local ready = character and character:GetAttribute("WardrobeReady") == true
	for _, slot in ipairs(slots) do
		local item = database.GetItem(player:GetAttribute("Clothing_" .. slot.Id) or "")
		local available = slot.Id == "Backpack" or database.GetSlot(slot.Id) ~= nil
		local equipped = (item and not item.BaseOnly) or (slot.Id == "Backpack" and (player:GetAttribute("Clothing_Backpack") or "") ~= "")
		slot.Button.BackgroundColor3 = equipped and green or grey
		local icon = slot.Button:FindFirstChild("SMIcon")
		if icon then for _, line in ipairs(icon:GetChildren()) do if line:IsA("Frame") then line.BackgroundTransparency = available and 0 or .65 end end end
		slot.Button.Active = available and ready == true
		slot.Stroke.Color = equipped and white or Theme.Line
		slot.Stroke.Transparency = equipped and .25 or .45
	end
end

for _, slot in ipairs(slots) do
	local object = button(overlay, slot.Name)
	object.Name = "ClothingSlot_" .. slot.Id
	object.AnchorPoint = Vector2.new(0.5, 0.5)
	Theme.Icon(object, slot.Id == "Backpack" and "Inventory" or slot.Id)
	object.TextWrapped = true
	rounded(object, UDim.new(0, 3))
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = 1.5
	stroke.Parent = object
	slot.Button = object
	slot.Stroke = stroke
	object.Activated:Connect(function()
		slotAction:Fire(slot.Id)
	end)
	if slot.Id == "Backpack" or database.GetSlot(slot.Id) then
		player:GetAttributeChangedSignal("Clothing_" .. slot.Id):Connect(refresh)
	end
end

local function sync()
	gui.Enabled = inventory.Enabled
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
	local height=math.max(1,inventory:GetAttribute("PreviewHeight") or viewport.Y)
	local left=inventory:GetAttribute("PreviewX") or 0
	local top=inventory:GetAttribute("PreviewY") or 0
	local touch=Input.IsTouch()
	local diameter=math.max(12,math.min(touch and 56 or 62,width*.18,height*.20))
	local gap=math.min(diameter+12,height/4)
	local firstY=top+height/2-gap*1.5
	local center=left+width/2
	local radius=math.max(0,width/2-diameter/2-4)
	for _,slot in ipairs(slots) do
		slot.Button.Size=UDim2.fromOffset(diameter,diameter)
		slot.Button.Position=UDim2.fromOffset(center+slot.Side*radius,firstY+(slot.Row-1)*gap)
	end
end)
player.CharacterAdded:Connect(function(character)
	if readyConnection then readyConnection:Disconnect() end
	readyConnection=character:GetAttributeChangedSignal("WardrobeReady"):Connect(refresh)
	refresh()
end)
if player.Character then readyConnection=player.Character:GetAttributeChangedSignal("WardrobeReady"):Connect(refresh) end
sync()
