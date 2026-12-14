local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = require(script.Parent:WaitForChild("InputController"))
local Weapon = require(script.Parent:WaitForChild("WeaponState"))
local CharacterState = require(script.Parent:WaitForChild("CharacterState"))
local Stamina = require(script.Parent:WaitForChild("StaminaController"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local WALK_SPEED = 7
local JOG_SPEED = 14
local SPRINT_SPEED = 22
local ACCELERATION = 56
local DECELERATION = 70
local TURN_RESPONSE = 14
local JUMP_HEIGHT = 4.4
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
	Stamina.Reset(humanoid)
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
	local shouldLock = wardrobeOpen() == true or Input.IsInventoryOpen() == true or Input.ReviewOpen() == true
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

	if not humanoid or not root or not character or character ~= player.Character then
		return
	end

	local now = os.clock()
	local state = CharacterState.Resolve(humanoid, locked, now)
	CharacterState.Publish(humanoid, state)
	local prone = humanoid:GetAttribute("SMProne")
	if state ~= "Grounded" or prone or not Input.CanLook() then Input.ReleaseLean() end
	local crouched = humanoid:GetAttribute("SMCrouched") == true
	local canJump = not crouched and requestedJump and CharacterState.CanJump(state, humanoid) and Input.CanLook() and now - lastJumpAt >= JUMP_COOLDOWN and Stamina.TryJump()
	humanoid.Jump = canJump
	if canJump then lastJumpAt = os.clock() end
	if CharacterState.BlocksMovement(state) then
		humanoid:SetAttribute("SMTargetSpeed", 0)
		speed = 0
		lastDirection = Vector3.zero
		humanoid.WalkSpeed = 0
		humanoid:Move(Vector3.zero, false)
		humanoid.Jump = false
		return
	end

	if state == "Seated" then
		if requestedJump and Input.CanLook() then humanoid.Sit=false end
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
	local target = moving and (prone and .47 or crouched and 6 or sprinting and Stamina.CanSprint() and SPRINT_SPEED or walking and WALK_SPEED or JOG_SPEED) or 0
	local aiming=Weapon.IsAiming() and state=="Grounded" and Input.CanLook()
	if aiming then target=math.min(target,crouched and 4 or 6) end
	humanoid:SetAttribute("SMTargetSpeed", target)
	local rate = target > speed and ACCELERATION or DECELERATION
	speed = approach(speed, target, rate * math.min(dt, 0.1))
	if prone then speed = math.min(speed,.47) end
	humanoid.WalkSpeed = speed

	if moving then
		lastDirection = direction
	elseif speed > 0.05 then
		humanoid:Move(lastDirection, false)
	else
		lastDirection = Vector3.zero
	end

	if moving or aiming or prone or (humanoid:GetAttribute("SMLean") or 0)~=0 then
		local facing=(aiming or prone or (humanoid:GetAttribute("SMLean") or 0) ~= 0) and workspace.CurrentCamera and workspace.CurrentCamera.CFrame.LookVector or direction
		local flat = Vector3.new(facing.X, 0, facing.Z)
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
