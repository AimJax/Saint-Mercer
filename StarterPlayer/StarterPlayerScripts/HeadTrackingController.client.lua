local Stack=require(script.Parent:WaitForChild("MotionStack"))
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Pose = require(script.Parent:WaitForChild("LocalPoseState"))
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local RESPONSE = 10
local RETURN_RESPONSE = 14
local EPSILON = math.rad(0.01)

local character
local humanoid
local root
local joint
local yaw = 0
local pitch = 0
local lastOffset = CFrame.identity
local menuOpen = false
local windowFocused = true
local nextSearch = 0
local behind = false

local function removeOffset()
	if lastOffset ~= CFrame.identity and joint and joint.Parent then
		joint.Transform = joint.Transform * lastOffset:Inverse()
	end
	lastOffset = CFrame.identity
end

local function reset()
	Pose.SetHead(nil, 0, 0)
	removeOffset()
	joint = nil
	yaw = 0
	pitch = 0
	nextSearch = 0
	behind = false
end

local function bind(model)
	reset()
	character = model
	humanoid = nil
	root = nil
	local h = model:WaitForChild("Humanoid", 10)
	local r = model:WaitForChild("HumanoidRootPart", 10)
	if player.Character ~= model or character ~= model then return end
	humanoid = h
	root = r
end

GuiService.MenuOpened:Connect(function() menuOpen = true end)
GuiService.MenuClosed:Connect(function() menuOpen = false end)
UserInputService.WindowFocusReleased:Connect(function() windowFocused = false end)
UserInputService.WindowFocused:Connect(function() windowFocused = true end)

Stack.undo(3,removeOffset)

Stack.apply(3,function(dt)
	if not character or character ~= player.Character or not humanoid or not root then return end
	if not joint or not joint:IsDescendantOf(character) then
		if os.clock() < nextSearch then return end
		reset()
		nextSearch = os.clock() + 0.5
		for _, candidate in ipairs(character:GetDescendants()) do
			if candidate.Name == "Neck" and (candidate:IsA("Motor6D") or candidate:IsA("AnimationConstraint")) then
				joint = candidate
				print("[HeadTracking] Found joint:", candidate:GetFullName(), candidate.ClassName)
				break
			end
		end
		if not joint then return end
	end

	local camera = workspace.CurrentCamera
	local gui = playerGui:FindFirstChild("Wardrobe")
	local state = humanoid:GetState()
	local allowed = camera and humanoid.Health > 0 and not humanoid.SeatPart
		and humanoid.FloorMaterial ~= Enum.Material.Air
		and (state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.Landed)
		and not (gui and gui:IsA("ScreenGui") and gui.Enabled)
		and not menuOpen and windowFocused and not UserInputService:GetFocusedTextBox()

	local targetYaw = 0
	local targetPitch = 0
	if allowed and not humanoid:GetAttribute("SMProne") and (humanoid:GetAttribute("SMLean") or 0)==0 then
		local velocity = root.AssemblyLinearVelocity
		local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		local yawLimit = 55
		local pitchLimit = 22
		if speed > 7 then
			local t = math.clamp((speed - 7) / 15, 0, 1)
			yawLimit = 45 + (15 - 45) * t
			pitchLimit = 20 + (8 - 20) * t
		else
			local t = math.clamp(speed / 7, 0, 1)
			yawLimit = 55 - 10 * t
			pitchLimit = 22 - 2 * t
		end

		local direction = root.CFrame:VectorToObjectSpace(camera.CFrame.LookVector)
		local flat = math.sqrt(direction.X * direction.X + direction.Z * direction.Z)
		local rawYaw = math.atan2(-direction.X, -direction.Z)
		local rawPitch = math.atan2(direction.Y, flat)
		local absoluteYaw = math.abs(rawYaw)

		if behind then
			if absoluteYaw < math.rad(135) then behind = false end
		elseif absoluteYaw > math.rad(150) then
			behind = true
		end

		local rearFade = 1 - math.clamp((absoluteYaw - math.rad(100)) / math.rad(45), 0, 1)
		if not behind then
			targetYaw = math.clamp(rawYaw, -math.rad(yawLimit), math.rad(yawLimit)) * rearFade
			targetPitch = math.clamp(rawPitch, -math.rad(pitchLimit), math.rad(pitchLimit)) * rearFade
		end
	else
		behind = false
	end

	local alpha = 1 - math.exp(-(allowed and RESPONSE or RETURN_RESPONSE) * dt)
	yaw += (targetYaw - yaw) * alpha
	pitch += (targetPitch - pitch) * alpha
	if targetYaw == 0 and math.abs(yaw) < EPSILON then yaw = 0 end
	if targetPitch == 0 and math.abs(pitch) < EPSILON then pitch = 0 end
	Pose.SetHead(character, yaw, pitch)
	if yaw == 0 and pitch == 0 then return end
	lastOffset = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	joint.Transform = joint.Transform * lastOffset
end)

player.CharacterRemoving:Connect(function(model)
	if character ~= model then return end
	reset()
	character = nil
	humanoid = nil
	root = nil
end)

player.CharacterAdded:Connect(bind)
if player.Character then task.spawn(bind, player.Character) end
