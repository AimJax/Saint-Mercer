local Stack=require(script.Parent:WaitForChild("MotionStack"))
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Pose = require(script.Parent:WaitForChild("LocalPoseState"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Blend=require(script.Parent:WaitForChild("GaitBlend"))
local MAX_PITCH = math.rad(8)
local MAX_ROLL = math.rad(12)
local RESPONSE = 12
local reportedMissing = false
local nextSearch = 0
local EPSILON = math.rad(0.01)

local character
local humanoid
local root
local joint
local previousVelocity
local previousForward
local pitch = 0
local roll = 0
local lastOffset = CFrame.identity

local function removeOffset()
	if lastOffset ~= CFrame.identity and joint and joint.Parent then
		joint.Transform = joint.Transform * lastOffset:Inverse()
	end
	lastOffset = CFrame.identity
end

local function reset()
	Pose.SetLean(nil, 0, 0)
	removeOffset()
	joint = nil
	previousVelocity = nil
	previousForward = nil
	pitch = 0
	roll = 0
end

local function bind(model)
	reset()
	character = model
	humanoid, root = nil, nil
	nextSearch = 0
	reportedMissing = false
	local h = model:WaitForChild("Humanoid", 10)
	local r = model:WaitForChild("HumanoidRootPart", 10)
	if player.Character ~= model or character ~= model then return end
	humanoid, root = h, r
end

Stack.undo(2,removeOffset)

Stack.apply(2,function(dt)
	if not character or character ~= player.Character or not humanoid or not root then return end
	local waist = joint
	if not waist or not waist:IsDescendantOf(character) then
		if os.clock() < nextSearch then return end
		nextSearch = os.clock() + 0.5
		waist = nil
		for _, candidate in ipairs(character:GetDescendants()) do
			if candidate.Name == "Waist" and (candidate:IsA("Motor6D") or candidate:IsA("AnimationConstraint")) then
				waist = candidate
				break
			end
		end
	end
	if not waist then
		if not reportedMissing then
			warn("[BodyLean] Waist animation joint not found")
			reportedMissing = true
		end
		reset()
		return
	end
	if joint ~= waist then
		reset()
		joint = waist
		print("[BodyLean] Found joint:", waist:GetFullName(), waist.ClassName)
	end

	local velocity = root.AssemblyLinearVelocity
	local flatVelocity = Vector3.new(velocity.X, 0, velocity.Z)
	local forward = root.CFrame.LookVector
	forward = Vector3.new(forward.X, 0, forward.Z)
	if forward.Magnitude < 0.01 then return end
	forward = forward.Unit
	local safeDt = math.max(dt, 1 / 240)
	local acceleration = previousVelocity and (flatVelocity - previousVelocity) / safeDt or Vector3.zero
	local turnRate = previousForward and math.atan2(previousForward:Cross(forward).Y, previousForward:Dot(forward)) / safeDt or 0
	previousVelocity = flatVelocity
	previousForward = forward

	local gui = playerGui:FindFirstChild("Wardrobe")
	local state = humanoid:GetState()
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
	local allowed = humanoid.Health > 0 and not humanoid.SeatPart and grounded
		and (state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.Landed)
		and not (gui and gui.Enabled)

	local targetPitch = 0
	local targetRoll = 0
	if allowed and not humanoid:GetAttribute("SMProne") and (humanoid:GetAttribute("SMLean") or 0)==0 then
		local speed = flatVelocity.Magnitude
		local factor = math.clamp(speed / 14, 0, 1)
		local forwardAcceleration = acceleration:Dot(forward)
		targetPitch = math.clamp(-forwardAcceleration / 65, -1, 1) * MAX_PITCH
		targetRoll = math.clamp(-turnRate / 5, -1, 1) * MAX_ROLL * factor
	end

	local alpha = 1 - math.exp(-RESPONSE * dt)
	pitch += (targetPitch - pitch) * alpha
	roll += (targetRoll - roll) * alpha
	if targetPitch == 0 and math.abs(pitch) < EPSILON then pitch = 0 end
	if targetRoll == 0 and math.abs(roll) < EPSILON then roll = 0 end
	local weight=1-math.abs(Blend.state(humanoid).amount or 0)
	Pose.SetLean(character, pitch*weight, roll*weight)
	if pitch == 0 and roll == 0 then return end
	lastOffset = CFrame.Angles(pitch*weight, 0, roll*weight)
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
