local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local WALK_SPEED = 7
local JOG_SPEED = 14
local SPRINT_SPEED = 22
local ACCELERATION = 56
local DECELERATION = 70
local TURN_RESPONSE = 14

local character
local humanoid
local root
local speed = 0
local lastDirection = Vector3.zero
local walking = false
local sprinting = false
local locked = false
local jumpWasEnabled = true

local function bindCharacter(model)
	character = model
	humanoid = nil
	root = nil
	local h = model:WaitForChild("Humanoid")
	local r = model:WaitForChild("HumanoidRootPart")
	if player.Character ~= model then return end
	humanoid = h
	root = r
	speed = 0
	lastDirection = Vector3.zero
	walking = false
	sprinting = false
	humanoid.AutoRotate = false
	humanoid.WalkSpeed = JOG_SPEED
	humanoid:SetAttribute("SMTargetSpeed", 0)
	jumpWasEnabled = humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping)
	if locked then humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false) end
	print("[Movement] Controller ready")
end

local function wardrobeOpen()
	local gui = playerGui:FindFirstChild("Wardrobe")
	return gui and gui:IsA("ScreenGui") and gui.Enabled
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or locked or wardrobeOpen() then return end
	if input.KeyCode == Enum.KeyCode.LeftAlt then
		walking = not walking
	elseif input.KeyCode == Enum.KeyCode.LeftShift then
		sprinting = true
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift then
		sprinting = false
	end
end)

UserInputService.WindowFocusReleased:Connect(function()
	sprinting = false
end)

local function approach(current, target, amount)
	return current + math.clamp(target - current, -amount, amount)
end

RunService:BindToRenderStep("SaintMercerMovement", Enum.RenderPriority.Character.Value + 1, function(dt)
	local shouldLock = wardrobeOpen() == true
	if shouldLock ~= locked then
		locked = shouldLock
		if locked then
			if humanoid then
				jumpWasEnabled = humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping)
				humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
			end
			sprinting = false
		else
			if humanoid then humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, jumpWasEnabled) end
		end
	end

	if not humanoid or not root or not character or character ~= player.Character or humanoid.Health <= 0 then
		return
	end

	if locked then
		humanoid:SetAttribute("SMTargetSpeed", 0)
		speed = 0
		lastDirection = Vector3.zero
		humanoid.WalkSpeed = 0
		humanoid:Move(Vector3.zero, false)
		humanoid.Jump = false
		return
	end

	if humanoid.SeatPart then
		humanoid:SetAttribute("SMTargetSpeed", 0)
		speed = 0
		lastDirection = Vector3.zero
		humanoid.AutoRotate = true
		return
	end
	humanoid.AutoRotate = false

	local direction = humanoid.MoveDirection
	local moving = direction.Magnitude > 0.05
	local target = moving and (sprinting and SPRINT_SPEED or walking and WALK_SPEED or JOG_SPEED) or 0
	humanoid:SetAttribute("SMTargetSpeed", target)
	local rate = target > speed and ACCELERATION or DECELERATION
	speed = approach(speed, target, rate * math.min(dt, 0.1))
	humanoid.WalkSpeed = speed

	if moving then
		lastDirection = direction
	elseif speed > 0.05 then
		humanoid:Move(lastDirection, false)
	else
		lastDirection = Vector3.zero
	end

	if moving then
		local flat = Vector3.new(direction.X, 0, direction.Z)
		if flat.Magnitude > 0.05 then
			local desired = CFrame.lookAt(root.Position, root.Position + flat.Unit)
			root.CFrame = root.CFrame:Lerp(desired, 1 - math.exp(-TURN_RESPONSE * dt))
		end
	end
end)

player.CharacterAdded:Connect(bindCharacter)
if player.Character then task.spawn(bindCharacter, player.Character) end
