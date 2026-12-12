local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local Input = require(script.Parent:WaitForChild("InputController"))
local SENSITIVITY = 0.003
local TOUCH_SENSITIVITY = 0.004
local MIN_DISTANCE = 6
local MAX_DISTANCE = 16
local BASE_FOV = 70
local JOG_FOV = 73
local SPRINT_FOV = 80
local fov = BASE_FOV
local distance = 10
local actualDistance = distance
local yaw = 0
local pitch = math.rad(12)
local focus
local active = false
local windowFocused = true
local menuOpen = false
local cameraRef
local characterRef
local cachedCharacter, cachedRoot, cachedHumanoid
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
local PITCH_MIN, PITCH_MAX = math.rad(-35), math.rad(65)
local FOCUS_OFFSET = Vector3.new(0, 1.3, 0)

local function setMouse(locked)
	local behavior = locked and Enum.MouseBehavior.LockCenter or Enum.MouseBehavior.Default
	if UserInputService.MouseBehavior ~= behavior then UserInputService.MouseBehavior = behavior end
	if UserInputService.MouseIconEnabled == locked then UserInputService.MouseIconEnabled = not locked end
end

local function releaseMouse()
	setMouse(false)
end

UserInputService.WindowFocusReleased:Connect(function()
	windowFocused = false
	releaseMouse()
end)

UserInputService.WindowFocused:Connect(function()
	windowFocused = true
end)

GuiService.MenuOpened:Connect(function()
	menuOpen = true
	releaseMouse()
end)

GuiService.MenuClosed:Connect(function()
	menuOpen = false
end)

UserInputService.InputChanged:Connect(function(input, processed)
	if processed or Input.IsTouch() or not active or Input.IsWardrobeOpen() or menuOpen or not windowFocused or UserInputService:GetFocusedTextBox() then return end
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		distance = math.clamp(distance - input.Position.Z * 1.5, MIN_DISTANCE, MAX_DISTANCE)
	end
end)

RunService:BindToRenderStep("SaintMercerCamera", Enum.RenderPriority.Camera.Value, function(dt)
	local camera = workspace.CurrentCamera
	local character = player.Character
	if cachedCharacter ~= character then
		cachedCharacter = character
		cachedRoot, cachedHumanoid = nil, nil
		params.FilterDescendantsInstances = character and {character} or {}
	end
	if character then
		if not cachedRoot or cachedRoot.Parent ~= character then cachedRoot = character:FindFirstChild("HumanoidRootPart") end
		if not cachedHumanoid or cachedHumanoid.Parent ~= character then cachedHumanoid = character:FindFirstChildOfClass("Humanoid") end
	end
	local root, humanoid = cachedRoot, cachedHumanoid

	if wardrobeOpen() or not camera or not root or not humanoid or humanoid.Health <= 0 then
		active = false
		fov = BASE_FOV
		releaseMouse()
		return
	end

	local target = root.Position + FOCUS_OFFSET
	if cameraRef ~= camera or characterRef ~= character then
		cameraRef = camera
		characterRef = character
		local look = root.CFrame.LookVector
		yaw = math.atan2(-look.X, -look.Z)
		pitch = math.rad(12)
		focus = target
		actualDistance = distance
		fov = BASE_FOV
	elseif not active then
		focus = target
		fov = BASE_FOV
	end

	active = true
	if camera.CameraType ~= Enum.CameraType.Scriptable then camera.CameraType = Enum.CameraType.Scriptable end

	local capture = Input.CanLook()
	local touchDelta, touchZoom = Input.ConsumeLook()
	if capture and Input.IsTouch() then
		releaseMouse()
		yaw -= touchDelta.X * TOUCH_SENSITIVITY
		pitch = math.clamp(pitch + touchDelta.Y * TOUCH_SENSITIVITY, PITCH_MIN, PITCH_MAX)
		distance = math.clamp(distance + touchZoom, MIN_DISTANCE, MAX_DISTANCE)
	elseif capture then
		setMouse(true)
		local delta = UserInputService:GetMouseDelta()
		yaw = yaw - delta.X * SENSITIVITY
		pitch = math.clamp(pitch + delta.Y * SENSITIVITY, PITCH_MIN, PITCH_MAX)
	else
		releaseMouse()
	end

	local targetFov = BASE_FOV
	local state = humanoid:GetState()
	if capture and not humanoid.SeatPart and humanoid.FloorMaterial ~= Enum.Material.Air and state == Enum.HumanoidStateType.Running then
		local velocity = root.AssemblyLinearVelocity
		local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		local intended = humanoid:GetAttribute("SMTargetSpeed") or 0
		if intended > 0 then
			speed = math.min(speed, intended)
			if speed <= 14 then
				targetFov = BASE_FOV + (JOG_FOV - BASE_FOV) * math.clamp((speed - 7) / 7, 0, 1)
			else
				targetFov = JOG_FOV + (SPRINT_FOV - JOG_FOV) * math.clamp((speed - 14) / 8, 0, 1)
			end
		end
	end
	local fovResponse = targetFov > fov and 5 or 8
	fov += (targetFov - fov) * (1 - math.exp(-fovResponse * dt))
	if math.abs(camera.FieldOfView - fov) > 0.0001 then camera.FieldOfView = fov end

	focus = focus:Lerp(target, 1 - math.exp(-22 * dt))
	local rotation = CFrame.fromOrientation(-pitch, yaw, 0)
	local offset = rotation:VectorToWorldSpace(Vector3.new(0, 0, distance))

	local hit = workspace:Spherecast(focus, 0.35, offset, params)
	local allowed = hit and math.max(0.2, hit.Distance - 0.15) or distance
	if allowed < actualDistance then
		actualDistance = allowed
	else
		actualDistance = actualDistance + (allowed - actualDistance) * (1 - math.exp(-12 * dt))
	end

	local position = focus + offset.Unit * actualDistance
	camera.CFrame = CFrame.lookAt(position, focus)
	camera.Focus = CFrame.new(focus)
end)

print("[Camera] Controller ready")
