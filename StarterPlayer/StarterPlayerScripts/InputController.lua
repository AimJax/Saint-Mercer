local Bind=require(game:GetService("ReplicatedStorage"):WaitForChild("MercerBindings"))
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Input = {}
local crouchRemote = game:GetService("ReplicatedStorage"):WaitForChild("SMCrouchRequest")
local changed = Instance.new("BindableEvent")
local wardrobe = Instance.new("BindableEvent")
Input.Changed = changed.Event
Input.WardrobeRequested = wardrobe.Event

local walking = false
local sprintHeld = false
local mobileSprintHeld = false
local touchMode = UIS.TouchEnabled and UIS.PreferredInput == Enum.PreferredInput.Touch
local menuOpen = false
local focused = true
local touches = {}
local lookDelta = Vector2.zero
local zoomDelta = 0
local pinchDistance
local jumpRequested = false
local jumpButton
local jumpConnection

function Input.IsTouch()
	return touchMode
end

function Input.IsWardrobeOpen()
	local gui = playerGui:FindFirstChild("Wardrobe")
	return gui and gui:IsA("ScreenGui") and gui.Enabled == true
end

function Input.ReviewOpen()
	local review=playerGui:FindFirstChild("SMAnimationReview")
	return review and review.Enabled
end

function Input.IsInventoryOpen()
	local gui = playerGui:FindFirstChild("SMInventoryUI")
	return gui and gui:IsA("ScreenGui") and gui.Enabled == true
end

function Input.CanLook()
	return not Input.ReviewOpen() and focused and not menuOpen and not UIS:GetFocusedTextBox() and not Input.IsWardrobeOpen() and not Input.IsInventoryOpen()
end

function Input.RequestJump()
	if Input.CanLook() then jumpRequested = true end
end

function Input.ConsumeJump()
	local requested = jumpRequested
	jumpRequested = false
	return requested
end

CAS:BindActionAtPriority("SMJumpOnce", function(_, state)
	if UIS:GetFocusedTextBox() or menuOpen then return Enum.ContextActionResult.Pass end
	if state == Enum.UserInputState.Begin then
		focused=true
		Input.RequestJump()
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.ContextActionPriority.High.Value + 1, Bind.Jump, Enum.KeyCode.ButtonA)

local function bindJumpButton()
	local touchGui = playerGui:FindFirstChild("TouchGui")
	local frame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
	local button = frame and frame:FindFirstChild("JumpButton")
	if button == jumpButton then return end
	if jumpConnection then jumpConnection:Disconnect(); jumpConnection = nil end
	jumpButton = button
	if button and button:IsA("GuiObject") then
		jumpConnection = button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then Input.RequestJump() end
		end)
	end
end

playerGui.DescendantAdded:Connect(function(object)
	if object.Name == "JumpButton" or object.Name == "TouchControlFrame" or object.Name == "TouchGui" then
		task.defer(bindJumpButton)
	end
end)
playerGui.DescendantRemoving:Connect(function(object)
	if object == jumpButton or object.Name == "TouchGui" then task.defer(bindJumpButton) end
end)
task.defer(bindJumpButton)

function Input.ToggleCrouch()
	if not Input.CanLook() then return end
	local character = player.Character
	local h = character and character:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 or h.FloorMaterial == Enum.Material.Air or h.SeatPart then return end
	Input.ResetSprint()
	crouchRemote:FireServer(character, "Crouch")
end

function Input.ToggleProne()
	if Input.CanLook() and player.Character then
		Input.ResetSprint()
		crouchRemote:FireServer(player.Character,"Prone")
	end
end

function Input.GetGait()
	return walking, sprintHeld or mobileSprintHeld
end

local function clearTouches()
	jumpRequested = false
	table.clear(touches)
	lookDelta = Vector2.zero
	zoomDelta = 0
	pinchDistance = nil
end

function Input.ResetSprint()
	sprintHeld = false
	mobileSprintHeld = false
	changed:Fire()
end

function Input.ToggleWalk()
	if not Input.CanLook() then return end
	walking = not walking
	mobileSprintHeld = false
	changed:Fire()
end

function Input.SetMobileSprint(held)
	held = held == true and touchMode and Input.CanLook()
	if mobileSprintHeld == held then return end
	mobileSprintHeld = held
	changed:Fire()
end

function Input.RequestWardrobe()
	if focused and not menuOpen and not UIS:GetFocusedTextBox() and not Input.IsInventoryOpen() then
		clearTouches()
		Input.ResetSprint()
		wardrobe:Fire()
	end
end

function Input.ConsumeLook()
	local delta, zoom = lookDelta, zoomDelta
	lookDelta, zoomDelta = Vector2.zero, 0
	return delta, zoom
end

UIS:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	local nextMode = UIS.TouchEnabled and UIS.PreferredInput == Enum.PreferredInput.Touch
	if nextMode ~= touchMode then
		touchMode = nextMode
		clearTouches()
		Input.ResetSprint()
		changed:Fire()
	end
end)

UIS.InputBegan:Connect(function(input, processed)
	-- A restored viewport can receive fresh input before WindowFocused.
	-- Keep releases cancelled and never carry held keys across focus changes.
	if not processed or input.UserInputType==Enum.UserInputType.Touch then
		focused=true
		menuOpen=GuiService.MenuIsOpen
	end
	if processed then return end
	if input.KeyCode == Bind.Wardrobe then
		Input.RequestWardrobe()
	elseif Input.CanLook() then
		if input.KeyCode == Bind.Walk then
			Input.ToggleWalk()
		elseif input.KeyCode == Bind.Prone then
			Input.ToggleProne()
		elseif input.KeyCode == Bind.Crouch then
			Input.ToggleCrouch()
		elseif input.KeyCode == Bind.Sprint then
			sprintHeld = true
			changed:Fire()
		end
	end
end)

UIS.InputEnded:Connect(function(input)
	if input.KeyCode == Bind.Sprint then
		sprintHeld = false
		changed:Fire()
	end
end)

UIS.WindowFocusReleased:Connect(function()
	focused = false
	clearTouches()
	Input.ResetSprint()
end)
UIS.WindowFocused:Connect(function() focused = true end)
GuiService.MenuOpened:Connect(function()
	menuOpen = true
	clearTouches()
	Input.ResetSprint()
end)
GuiService.MenuClosed:Connect(function() menuOpen = false end)
player.CharacterAdded:Connect(function()
	walking = false
	clearTouches()
	Input.ResetSprint()
end)

local function position(input)
	return Vector2.new(input.Position.X, input.Position.Y)
end

local function touchPair()
	local first, second
	for _, p in pairs(touches) do
		if not first then first = p else second = p; break end
	end
	return first, second
end

UIS.TouchStarted:Connect(function(input, processed)
	if processed or not touchMode or not Input.CanLook() then return end
	local camera = workspace.CurrentCamera
	if not camera or input.Position.X < camera.ViewportSize.X * 0.45 then return end
	local a, b = touchPair()
	if a and b then return end
	touches[input] = position(input)
	a, b = touchPair()
	pinchDistance = b and (a - b).Magnitude or nil
end)

UIS.TouchMoved:Connect(function(input)
	local old = touches[input]
	if not old then return end
	if not Input.CanLook() then clearTouches(); return end
	local new = position(input)
	touches[input] = new
	local a, b = touchPair()
	if b then
		local distance = (a - b).Magnitude
		if pinchDistance then zoomDelta += (pinchDistance - distance) * 0.025 end
		pinchDistance = distance
	else
		lookDelta += new - old
	end
end)

UIS.TouchEnded:Connect(function(input)
	touches[input] = nil
	local a, b = touchPair()
	pinchDistance = b and (a - b).Magnitude or nil
end)

return Input
