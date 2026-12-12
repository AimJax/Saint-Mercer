local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = require(script.Parent:WaitForChild("InputController"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local WALK_SPEED = 7
local JOG_SPEED = 14
local SPRINT_SPEED = 22
local ACCELERATION = 56
local DECELERATION = 70
local TURN_RESPONSE = 14
local JUMP_HEIGHT = 2.2
local JUMP_COOLDOWN = 0.65
local lastJumpAt = -math.huge

local character
local humanoid
local root
local speed = 0
local lastDirection = Vector3.zero
local locked = false
local jumpWasEnabled = true

local function bindCharacter(model)
	character = model
	humanoid = nil
	root = nil
	local h = model:WaitForChild("Humanoid", 10)
	local r = model:WaitForChild("HumanoidRootPart", 10)
	if player.Character ~= model or character ~= model or not h or not r then return end
	humanoid = h
	root = r
	speed = 0
	lastJumpAt = -math.huge
	Input.ConsumeJump()
	lastDirection = Vector3.zero
	humanoid.AutoRotate = false
	humanoid.WalkSpeed = JOG_SPEED
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = JUMP_HEIGHT
	humanoid:SetAttribute("SMTargetSpeed", 0)
	jumpWasEnabled = humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping)
	if locked then humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false) end
	print("[Movement] Controller ready")
end

local function wardrobeOpen()
	local gui = playerGui:FindFirstChild("Wardrobe")
	return gui and gui:IsA("ScreenGui") and gui.Enabled
end

local function approach(current, target, amount)
	return current + math.clamp(target - current, -amount, amount)
end

RunService:BindToRenderStep("SaintMercerMovement", Enum.RenderPriority.Character.Value + 1, function(dt)
	local requestedJump = Input.ConsumeJump()
	local shouldLock = wardrobeOpen() == true
	if shouldLock ~= locked then
		locked = shouldLock
		if locked then
			if humanoid then
				jumpWasEnabled = humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping)
				humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
			end
			Input.ResetSprint()
		else
			if humanoid then humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, jumpWasEnabled) end
		end
	end

	if not humanoid or not root or not character or character ~= player.Character or humanoid.Health <= 0 then
		return
	end

	local recovering = (humanoid:GetAttribute("SMHardLandingUntil") or 0) > os.clock() and not humanoid.SeatPart
	local state = humanoid:GetState()
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air and (state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.Landed)
	local canJump = requestedJump and not locked and not recovering and not humanoid.SeatPart and grounded and Input.CanLook() and os.clock() - lastJumpAt >= JUMP_COOLDOWN
	humanoid.Jump = canJump
	if canJump then lastJumpAt = os.clock() end
	if locked or recovering then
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
	local walking, sprinting = Input.GetGait()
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

player.CharacterRemoving:Connect(function(model)
	if character ~= model then return end
	character, humanoid, root = nil, nil, nil
	speed = 0
	lastDirection = Vector3.zero
end)

player.CharacterAdded:Connect(bindCharacter)
if player.Character then task.spawn(bindCharacter, player.Character) end
