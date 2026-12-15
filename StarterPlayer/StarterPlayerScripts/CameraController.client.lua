local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Input = require(script.Parent:WaitForChild("InputController"))
local Weapon = require(script.Parent:WaitForChild("WeaponState"))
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
local Blend=require(script.Parent:WaitForChild("GaitBlend"))
local postureHeight=1.3
local active = false
local windowFocused = true
local menuOpen = false
local cameraRef
local characterRef
local landingSequence
local landingStart = 0
local landingStrength = 0
local landingDuration = 0.3
local gaitPhase = 0
local gaitAmplitude = 0
local ragdollOffset = Vector3.zero
local wasRagdolled = false
local recoveryOffset = Vector3.zero
local aimBlend=0
local RS=game:GetService("ReplicatedStorage")
local Profiles=require(RS:WaitForChild("WeaponDefinitions"))

local impulses={}
local random=Random.new()
local function clearRecoil()
	table.clear(impulses)
end
Weapon.Shot.Event:Connect(function(shooter,id,key,seq)
	if shooter~=player or player:GetAttribute("SMHeldId")~=id or not Input.CanLook() or not Weapon.IsAiming() then return end
	local profile=Profiles[key]
	if not profile then return end
	local heavy=key=="revolver_heavy"
	table.insert(impulses,{
		age=0, duration=heavy and .13 or .085,
		pitch=math.rad(profile.CameraKick or 3),
		yaw=math.rad(math.sin(seq*2.4)*(profile.CameraSideKick or .5)),
		settle=heavy and .30 or .17,
		roll=math.rad(random:NextNumber(-1,1)*(heavy and .85 or .35)),
		back=heavy and .13 or .055,
	})
end)
-- Integral of a smooth impulse: exact final displacement regardless of frame rate.
local function curve(t)
	t=math.clamp(t,0,1)
	return t*t*(3-2*t)
end

local function wardrobeOpen()
	local gui = playerGui:FindFirstChild("Wardrobe")
	return gui and gui:IsA("ScreenGui") and gui.Enabled
end

local function releaseMouse()
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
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
	if processed or Input.IsTouch() or not active or wardrobeOpen() or Input.IsInventoryOpen() or menuOpen or not windowFocused or UserInputService:GetFocusedTextBox() then return end
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		distance = math.clamp(distance - input.Position.Z * 1.5, MIN_DISTANCE, MAX_DISTANCE)
	end
end)

RunService:BindToRenderStep("SaintMercerCamera", Enum.RenderPriority.Camera.Value, function(dt)
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")

	local ragdolled = humanoid and humanoid:GetAttribute("SMRagdolled") == true
	if wardrobeOpen() or Input.IsInventoryOpen() or not camera or not root or not humanoid or (humanoid.Health <= 0 and not ragdolled) then
		active = false
		landingSequence = nil
		landingStrength = 0
		gaitAmplitude = 0
		gaitPhase = 0
		fov = BASE_FOV
		aimBlend=0
		if humanoid and humanoid.Health>0 then
			for _,shot in impulses do
				local remaining=1-curve(shot.age/shot.duration)
				pitch=math.clamp(pitch-shot.pitch*remaining,math.rad(-35),math.rad(65))
				yaw+=shot.yaw*remaining
			end
		end
		clearRecoil()
		releaseMouse()
		return
	end

	local crouched = humanoid:GetAttribute("SMCrouched") == true
	local anchor = root
	if ragdolled then
		anchor = character:FindFirstChild("LowerTorso") or root
	end
	local gait=Blend.state(humanoid)
	local height=humanoid:GetAttribute("SMProne") and -1.55 or crouched and .65 or 1.3
	if characterRef~=character then postureHeight=height end
	postureHeight+=(height-postureHeight)*(1-math.exp(-dt*(height<0 and 6 or 11)))
	local target = (ragdolled and anchor:GetRenderCFrame().Position or anchor.Position) + Vector3.new(0, ragdolled and 0.35 or postureHeight, 0)
	if cameraRef ~= camera or characterRef ~= character then
		clearRecoil()
		cameraRef = camera
		characterRef = character
		wasRagdolled = false
		ragdollOffset = Vector3.zero
		recoveryOffset = Vector3.zero
		gaitAmplitude = 0
		gaitPhase = 0
		landingSequence = humanoid:GetAttribute("SMLandingSequence") or 0
		landingStrength = 0
		local look = root.CFrame.LookVector
		yaw = math.atan2(-look.X, -look.Z)
		pitch = math.rad(12)
		focus = target
		actualDistance = distance
		fov = BASE_FOV
	elseif not active then
		landingSequence = humanoid:GetAttribute("SMLandingSequence") or 0
		landingStrength = 0
		focus = target
		fov = BASE_FOV
	end

	active = true
	camera.CameraType = Enum.CameraType.Scriptable

	local capture = Input.CanLook() and humanoid.Health > 0
	local sequence = humanoid:GetAttribute("SMLandingSequence") or 0
	local now = os.clock()
	if not capture or humanoid.SeatPart or ragdolled then
		landingSequence = sequence
		landingStrength = 0
	elseif sequence ~= landingSequence then
		landingSequence = sequence
		local speed = humanoid:GetAttribute("SMLandingImpactSpeed") or 0
		local drop = humanoid:GetAttribute("SMLandingDrop") or 0
		local severity = math.clamp((speed - 18) / 82, 0, 1)
		local dropFactor = math.clamp(drop / 15, 0, 1)
		landingStrength = severity * (0.85 + 4.15 * dropFactor)
		landingDuration = 0.28 + 0.30 * dropFactor
		landingStart = now
	end
	local touchDelta, touchZoom = Input.ConsumeLook()
	if capture and Input.IsTouch() then
		releaseMouse()
		yaw -= touchDelta.X * TOUCH_SENSITIVITY
		pitch = math.clamp(pitch + touchDelta.Y * TOUCH_SENSITIVITY, math.rad(-35), math.rad(65))
		distance = math.clamp(distance + touchZoom, MIN_DISTANCE, MAX_DISTANCE)
	elseif capture then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
		local delta = UserInputService:GetMouseDelta()
		yaw = yaw - delta.X * SENSITIVITY
		pitch = math.clamp(pitch + delta.Y * SENSITIVITY, math.rad(-35), math.rad(65))
	else
		releaseMouse()
	end

	local aiming=capture and not ragdolled and Weapon.IsAiming()
	local recoilRoll,recoilBack=0,0
	if not ragdolled then
		for i=#impulses,1,-1 do
			local shot=impulses[i]
			local old=curve(shot.age/shot.duration)
			shot.age+=dt
			local progress=curve(shot.age/shot.duration)
			local increment=progress-old
			pitch=math.clamp(pitch-shot.pitch*increment,math.rad(-35),math.rad(65))
			yaw+=shot.yaw*increment
			-- Small secondary physical motion settles without undoing the aim displacement.
			local t=math.clamp(shot.age/shot.settle,0,1)
			local pulse=math.sin(math.pi*t)*(1-t)
			recoilRoll+=shot.roll*pulse
			recoilBack+=shot.back*pulse
			if t>=1 then table.remove(impulses,i) end
		end
	else
		clearRecoil()
	end
	aimBlend+=((aiming and 1 or 0)-aimBlend)*(1-math.exp(-12*dt))
	local targetFov = BASE_FOV
	local state = humanoid:GetState()
	local gaitSpeed = 0
	if capture and not ragdolled and not humanoid.SeatPart and humanoid.FloorMaterial ~= Enum.Material.Air and state == Enum.HumanoidStateType.Running then
		local velocity = root.AssemblyLinearVelocity
		local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		local intended = humanoid:GetAttribute("SMTargetSpeed") or 0
		if intended > 0 then
			speed = math.min(speed, intended)
			if speed > 0.5 and (humanoid:GetAttribute("SMHardLandingUntil") or 0) <= now then gaitSpeed = speed end
			if speed <= 14 then
				targetFov = BASE_FOV + (JOG_FOV - BASE_FOV) * math.clamp((speed - 7) / 7, 0, 1)
			else
				targetFov = JOG_FOV + (SPRINT_FOV - JOG_FOV) * math.clamp((speed - 14) / 8, 0, 1)
			end
		end
	end
	local gaitTarget = 0
	local cadence = 1.8
	if gaitSpeed > 0 then
		if gaitSpeed <= 7 then
			gaitTarget = 0.6 * gaitSpeed / 7
			cadence = 1.8
		elseif gaitSpeed <= 14 then
			local alpha = (gaitSpeed - 7) / 7
			gaitTarget = 0.6 + 0.65 * alpha
			cadence = 1.8 + 0.8 * alpha
		else
			local alpha = math.clamp((gaitSpeed - 14) / 8, 0, 1)
			gaitTarget = 1.25 + 0.75 * alpha
			cadence = 2.6 + 0.65 * alpha
		end
	end
	targetFov=targetFov+(64-targetFov)*aimBlend
	gaitTarget*=1-.8*aimBlend
	gaitAmplitude += (gaitTarget - gaitAmplitude) * (1 - math.exp(-10 * dt))
	if not capture or ragdolled then gaitAmplitude = 0 end
	if gaitAmplitude > 0.001 then
		gaitPhase = (gaitPhase + math.pi * cadence * math.min(dt, 0.1)) % (2 * math.pi)
	else
		gaitAmplitude = 0
		gaitPhase = 0
	end
	local fovResponse = targetFov > fov and 5 or 8
	fov += (targetFov - fov) * (1 - math.exp(-fovResponse * dt))
	camera.FieldOfView = fov

	if ragdolled then
		-- Follow the rendered body rather than a delayed world-space focus.
		-- Smooth only the transition offset, not the falling body's translation.
		if not wasRagdolled then
			recoveryOffset = Vector3.zero
			ragdollOffset = focus - target
			if ragdollOffset.Magnitude > 2 then ragdollOffset = ragdollOffset.Unit * 2 end
		end
		ragdollOffset *= math.exp(-24 * dt)
		focus = target + ragdollOffset
	elseif wasRagdolled then
		recoveryOffset = focus - target
		if recoveryOffset.Magnitude > 2 then recoveryOffset = recoveryOffset.Unit * 2 end
		recoveryOffset *= math.exp(-14 * dt)
		focus = target + recoveryOffset
	elseif recoveryOffset.Magnitude > 0.01 then
		recoveryOffset *= math.exp(-14 * dt)
		focus = target + recoveryOffset
	else
		recoveryOffset = Vector3.zero
		focus = focus:Lerp(target, 1 - math.exp(-22 * dt))
	end
	wasRagdolled = ragdolled
	local rotation = CFrame.fromOrientation(-pitch, yaw, 0)
	local offset = rotation:VectorToWorldSpace(Vector3.new(3.15*aimBlend,(.65+.3*gait.low)*aimBlend,distance+(6.8-distance)*aimBlend))
	local desiredDistance=offset.Magnitude

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {character}
	params.RespectCanCollide = true
	local hit = workspace:Spherecast(focus, 0.35, offset, params)
	local allowed = hit and math.max(0.2, hit.Distance - 0.15) or desiredDistance
	if allowed < actualDistance then
		actualDistance = allowed
	else
		actualDistance = actualDistance + (allowed - actualDistance) * (1 - math.exp(-12 * dt))
	end

	local position = focus + offset.Unit * actualDistance
	local view = CFrame.lookAt(position, position+rotation.LookVector)
	if landingStrength > 0 then
		local t = (now - landingStart) / landingDuration
		if t >= 1 then
			landingStrength = 0
		else
			local dip = math.sin(math.pi * t) * (1 - t)
			local rebound = math.sin(2 * math.pi * t) * (1 - t) ^ 2
			view *= CFrame.Angles(math.rad(-landingStrength * 2.4 * dip), 0, math.rad(landingStrength * 0.55 * rebound))
		end
	end
	if gaitAmplitude > 0 then
		local step = math.sin(gaitPhase * 2)
		view *= CFrame.Angles(math.rad(step * gaitAmplitude * 0.12), 0, 0)
	end
	view *= CFrame.new(0,0,recoilBack)*CFrame.Angles(0,0,recoilRoll)
	camera.CFrame = view
	camera.Focus = CFrame.new(focus)
end)

print("[Camera] Controller ready")
