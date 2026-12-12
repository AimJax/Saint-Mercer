local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Input = require(script.Parent:WaitForChild("InputController"))
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "SMStats"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.Parent = player:WaitForChild("PlayerGui")

local track = Instance.new("Frame")
track.AnchorPoint = Vector2.new(0, 0.5)
track.Size = UDim2.fromOffset(9, 112)
track.BackgroundColor3 = Color3.fromRGB(22, 25, 29)
track.BackgroundTransparency = 1
track.BorderSizePixel = 0
track.ClipsDescendants = true
track.Parent = gui

local fill = Instance.new("Frame")
fill.AnchorPoint = Vector2.new(0, 1)
fill.Position = UDim2.fromScale(0, 1)
fill.Size = UDim2.fromScale(1, 1)
fill.BackgroundColor3 = Color3.fromRGB(86, 190, 110)
fill.BackgroundTransparency = 1
fill.BorderSizePixel = 0
fill.Parent = track

local humanoid
local connections = {}
local sizeTween, fadeTween, trackTween
local shown = false
local function layout()
	track.Position = UDim2.new(0, 14, Input.IsTouch() and 0.36 or 0.65, 0)
	track.Size = UDim2.fromOffset(Input.IsTouch() and 8 or 9, Input.IsTouch() and 82 or 112)
end

local function refresh()
	local value = humanoid and humanoid:GetAttribute("SMStamina") or 100
	local exhausted = humanoid and humanoid:GetAttribute("SMExhausted") == true
	local visible = humanoid ~= nil and humanoid.Health > 0 and value < 100 and not Input.IsWardrobeOpen()
	if sizeTween then sizeTween:Cancel() end
	sizeTween = TweenService:Create(fill, TweenInfo.new(0.12, Enum.EasingStyle.Linear), {Size = UDim2.fromScale(1, math.clamp(value / 100, 0, 1))})
	sizeTween:Play()
	fill.BackgroundColor3 = exhausted and Color3.fromRGB(43, 112, 63) or value <= 25 and Color3.fromRGB(70, 155, 89) or Color3.fromRGB(86, 190, 110)
	if visible ~= shown then
		shown = visible
		if fadeTween then fadeTween:Cancel() end
		if trackTween then trackTween:Cancel() end
		fadeTween = TweenService:Create(fill, TweenInfo.new(0.25), {BackgroundTransparency = visible and 0.15 or 1})
		trackTween = TweenService:Create(track, TweenInfo.new(0.25), {BackgroundTransparency = visible and 0.18 or 1})
		fadeTween:Play()
		trackTween:Play()
	end
end

local function clear()
	for _, connection in ipairs(connections) do connection:Disconnect() end
	table.clear(connections)
	humanoid = nil
	refresh()
end

local function bind(character)
	clear()
	local h = character:WaitForChild("Humanoid", 10)
	if not h or player.Character ~= character then return end
	humanoid = h
	for _, name in ipairs({"SMStamina", "SMExhausted"}) do
		table.insert(connections, h:GetAttributeChangedSignal(name):Connect(refresh))
	end
	table.insert(connections, h.Died:Connect(refresh))
	refresh()
end

local playerGui = player:WaitForChild("PlayerGui")
local wardrobeConnection
local function bindWardrobe()
	if wardrobeConnection then wardrobeConnection:Disconnect(); wardrobeConnection = nil end
	local wardrobe = playerGui:FindFirstChild("Wardrobe")
	if wardrobe and wardrobe:IsA("ScreenGui") then
		wardrobeConnection = wardrobe:GetPropertyChangedSignal("Enabled"):Connect(refresh)
	end
	refresh()
end
playerGui.ChildAdded:Connect(function(child) if child.Name == "Wardrobe" then bindWardrobe() end end)
playerGui.ChildRemoved:Connect(function(child) if child.Name == "Wardrobe" then bindWardrobe() end end)
Input.Changed:Connect(layout)
player.CharacterAdded:Connect(bind)
player.CharacterRemoving:Connect(clear)
layout()
bindWardrobe()
if player.Character then task.spawn(bind, player.Character) end
