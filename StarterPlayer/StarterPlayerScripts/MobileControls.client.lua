local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = require(script.Parent:WaitForChild("InputController"))

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "SMMobileControls"
gui.ResetOnSpawn = false
gui.DisplayOrder = 4
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local neutral = Color3.fromRGB(38, 43, 50)
local active = Color3.fromRGB(54, 112, 83)

local function create(name, label, action)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = label
	button.AnchorPoint = Vector2.new(1, 1)
	button.BackgroundColor3 = neutral
	button.BackgroundTransparency = 0.18
	button.BorderSizePixel = 0
	button.TextColor3 = Color3.fromRGB(240, 242, 245)
	button.Font = Enum.Font.GothamMedium
	button.TextSize = 14
	button.AutoButtonColor = false
	button.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = button
	button.Activated:Connect(action)
	return button
end

local walk = create("Walk", "Walk", Input.ToggleWalk)
local sprint = create("Sprint", "Sprint", Input.ToggleSprint)
local wardrobe = create("Wardrobe", "Clothes", Input.RequestWardrobe)

local function refresh()
	local walking, sprinting = Input.GetGait()
	walk.BackgroundColor3 = walking and active or neutral
	sprint.BackgroundColor3 = sprinting and active or neutral
end

Input.Changed:Connect(refresh)
refresh()

RunService.RenderStepped:Connect(function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local open = Input.IsWardrobeOpen()
	gui.Enabled = Input.IsTouch() and humanoid ~= nil and humanoid.Health > 0 and not open
	if not gui.Enabled then return end
	local height = gui.AbsoluteSize.Y
	local size = math.clamp(math.floor(height * 0.13), 48, 72)
	local edge = 14
	local jumpReserve = math.max(128, math.floor(height * 0.29))
	walk.Size = UDim2.fromOffset(size, size)
	sprint.Size = UDim2.fromOffset(size, size)
	wardrobe.Size = UDim2.fromOffset(math.max(88, size), 48)
	sprint.Position = UDim2.new(1, -edge, 1, -jumpReserve)
	walk.Position = UDim2.new(1, -edge - size - 10, 1, -jumpReserve)
	wardrobe.AnchorPoint = Vector2.new(1, 0)
	wardrobe.Position = UDim2.new(1, -edge, 0, 54)
	walk.Visible = not humanoid.SeatPart
	sprint.Visible = not humanoid.SeatPart
end)
