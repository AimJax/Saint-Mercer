local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Theme = require(script.Parent:WaitForChild("UITheme"))
local Input = require(script.Parent:WaitForChild("InputController"))

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "SMMobileControls"
gui.ResetOnSpawn = false
gui.DisplayOrder = 4
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local neutral = Theme.Button
local active = Theme.Active

local function create(name, label, action)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = label
	button.AnchorPoint = Vector2.new(1, 1)
	button.BackgroundColor3 = neutral
	button.BackgroundTransparency = 0.55
	button.BorderSizePixel = 0
	button.TextColor3 = Color3.fromRGB(240, 242, 245)
	button.Font = Enum.Font.GothamMedium
	button.TextSize = 14
	button.AutoButtonColor = false
	button.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(185, 194, 201)
	stroke.Transparency = 0.65
	stroke.Thickness = 1
	stroke.Parent = button
	if action then button.Activated:Connect(action) end
	return button
end

local walk = create("Walk", "", Input.ToggleWalk)
Theme.Icon(walk,"Walk")
local sprint = create("Sprint", "", nil)
Theme.Icon(sprint,"Sprint")
local crouch = create("Crouch", "", Input.ToggleCrouch)
Theme.Icon(crouch,"Crouch")
local utilityOpen = false
local wardrobe = create("Wardrobe", "Clothes", function()
	utilityOpen = false
	Input.RequestWardrobe()
end)
local utility = create("Utility", "⋯", function()
	utilityOpen = not utilityOpen
	wardrobe.Visible = utilityOpen
end)
Theme.Icon(wardrobe,"Inventory")
Theme.Icon(utility,"Utility")
local sprintTouch
local function releaseSprint()
	sprintTouch = nil
	Input.SetMobileSprint(false)
end
sprint.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch and not sprintTouch then
		sprintTouch = input
		Input.SetMobileSprint(true)
	end
end)
UIS.InputEnded:Connect(function(input)
	if input == sprintTouch then releaseSprint() end
end)
UIS.WindowFocusReleased:Connect(releaseSprint)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled then
		releaseSprint()
		utilityOpen = false
		wardrobe.Visible = false
	end
end)

local playerGui = player:WaitForChild("PlayerGui")
local humanoid
local characterConnections = {}
local wardrobeConnection
local stickConnections = {}
local stick
local frame
local queued = false
local stickQueued = false

local function disconnectAll(connections)
	for _, connection in ipairs(connections) do connection:Disconnect() end
	table.clear(connections)
end

local function refresh()
	local walking, sprinting = Input.GetGait()
	walk.BackgroundColor3 = walking and active or neutral
	sprint.BackgroundColor3 = sprinting and active or neutral
	gui.Enabled = Input.IsTouch() and humanoid ~= nil and humanoid.Health > 0 and not Input.IsWardrobeOpen() and not Input.IsInventoryOpen()
	local touchGui = playerGui:FindFirstChild("TouchGui")
	if touchGui and touchGui:IsA("ScreenGui") then touchGui.Enabled = not Input.IsInventoryOpen() end
	local onFoot = humanoid ~= nil and not humanoid.SeatPart
	crouch.Visible = onFoot
	local crouched = humanoid and humanoid:GetAttribute("SMCrouched") == true
	crouch.BackgroundColor3 = crouched and active or neutral
	crouch.BackgroundTransparency = crouched and 0.25 or 0.55
	walk.Visible = onFoot
	sprint.Visible = onFoot
	utility.Visible = onFoot
	wardrobe.Visible = false
	utility.Visible = false
	if not onFoot or not sprinting then releaseSprint() end
	sprint.BackgroundTransparency = sprinting and 0.25 or 0.55
	walk.BackgroundTransparency = walking and 0.25 or 0.55
end

local function layout()
	local height = gui.AbsoluteSize.Y
	local size = math.clamp(math.floor(height * 0.12), 44, 64)
	local edge = 18
	local jumpReserve = math.max(118, math.floor(height * 0.30))
	walk.Size = UDim2.fromOffset(math.max(48, size), 34)
	walk.AnchorPoint = Vector2.new(0.5, 1)
	walk.Position = UDim2.new(0, 82, 1, -math.max(156, height * 0.46))
	crouch.Size = UDim2.fromOffset(size, size)
	crouch.Position = UDim2.new(1, -edge - size - 12, 1, -jumpReserve)
	sprint.Size = UDim2.fromOffset(size, size)
	sprint.Position = UDim2.new(1, -edge, 1, -jumpReserve)
	utility.Size = UDim2.fromOffset(42, 42)
	utility.Position = UDim2.new(1, -edge, 0.48, 0)
	wardrobe.Size = UDim2.fromOffset(80, 44)
	wardrobe.Position = UDim2.new(1, -edge - 52, 0.48, 0)
end

local function positionThumbstick()
	if not Input.IsTouch() or not stick or not frame or not stick:IsDescendantOf(playerGui) then return end
	local scale = stick:FindFirstChild("SMJoystickScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "SMJoystickScale"
		scale.Scale = 1.45
		scale.Parent = stick
	elseif scale.Scale ~= 1.45 then
		scale.Scale = 1.45
	end
	local anchor = Vector2.new(0.5, 0.5)
	if stick.AnchorPoint ~= anchor then stick.AnchorPoint = anchor end
	local radius = stick.AbsoluteSize.X / 2
	local position = UDim2.new(0, math.max(76, radius + 24), 1, -math.max(frame.AbsoluteSize.Y * 0.28, radius + 24))
	if stick.Position ~= position then stick.Position = position end
end

local function schedulePosition()
	if stickQueued then return end
	stickQueued = true
	task.defer(function()
		stickQueued = false
		positionThumbstick()
	end)
end

local function bindThumbstick()
	local touchGui = playerGui:FindFirstChild("TouchGui")
	local nextFrame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
	local nextStick = nextFrame and (nextFrame:FindFirstChild("ClassicThumbstickFrame") or nextFrame:FindFirstChild("ThumbstickFrame"))
	if nextStick and not nextStick:IsA("GuiObject") then nextStick = nil end
	if nextStick ~= stick or nextFrame ~= frame then
		disconnectAll(stickConnections)
		stick, frame = nextStick, nextFrame
		if stick and frame then
			for _, property in ipairs({"AbsoluteSize", "Position", "AnchorPoint"}) do
				table.insert(stickConnections, stick:GetPropertyChangedSignal(property):Connect(schedulePosition))
			end
			table.insert(stickConnections, frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(schedulePosition))
		end
	end
	schedulePosition()
end

local function scheduleRefresh()
	if queued then return end
	queued = true
	task.defer(function()
		queued = false
		refresh()
		bindThumbstick()
	end)
end

local function bindWardrobe()
	if wardrobeConnection then wardrobeConnection:Disconnect(); wardrobeConnection = nil end
	local screen = playerGui:FindFirstChild("SMInventoryUI")
	if screen and screen:IsA("ScreenGui") then
		wardrobeConnection = screen:GetPropertyChangedSignal("Enabled"):Connect(scheduleRefresh)
	end
	scheduleRefresh()
end

local function bindCharacter(character)
	disconnectAll(characterConnections)
	humanoid = nil
	scheduleRefresh()
	local nextHumanoid = character:WaitForChild("Humanoid", 10)
	if player.Character ~= character or not nextHumanoid or not nextHumanoid:IsA("Humanoid") then return end
	disconnectAll(characterConnections)
	humanoid = nextHumanoid
	table.insert(characterConnections, humanoid:GetAttributeChangedSignal("SMCrouched"):Connect(scheduleRefresh))
	table.insert(characterConnections, humanoid.Died:Connect(scheduleRefresh))
	table.insert(characterConnections, humanoid:GetPropertyChangedSignal("SeatPart"):Connect(scheduleRefresh))
	scheduleRefresh()
end

player.CharacterAdded:Connect(bindCharacter)
player.CharacterRemoving:Connect(function(character)
	if humanoid and humanoid:IsDescendantOf(character) then
		disconnectAll(characterConnections)
		humanoid = nil
	end
	scheduleRefresh()
end)

local function hierarchyChanged(object)
	if object.Name == "SMInventoryUI" and object.Parent == playerGui then
		bindWardrobe()
	elseif object.Name == "TouchGui" or object.Name == "TouchControlFrame" or object.Name == "ClassicThumbstickFrame" or object.Name == "ThumbstickFrame" then
		scheduleRefresh()
	end
end

playerGui.DescendantAdded:Connect(hierarchyChanged)
playerGui.DescendantRemoving:Connect(function(object)
	if object.Name == "SMInventoryUI" and object.Parent == playerGui then
		task.defer(bindWardrobe)
	elseif object == stick or object == frame or object.Name == "TouchGui" then
		scheduleRefresh()
	end
end)

Input.Changed:Connect(scheduleRefresh)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()
bindWardrobe()
if player.Character then task.spawn(bindCharacter, player.Character) end
scheduleRefresh()
