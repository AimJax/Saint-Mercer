local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local config = require(ReplicatedStorage:WaitForChild("AnimationConfig"))
local footsteps = require(script.Parent:WaitForChild("FootstepController"))
local CharacterState = require(script.Parent:WaitForChild("CharacterState"))
local Weapon = require(script.Parent:WaitForChild("WeaponState"))
local Input = require(script.Parent:WaitForChild("InputController"))
local muteConnection
local markerConnections = {}
local character
local humanoid
local root
local tracks = {}
local aimTracks = {}
local aimWeights = {}
local aimDominant
local aimWasMoving = false
local current
local currentName
local generation = 0
local stateConnection
local deathConnection
local animateConnection
local defaultAnimate
local defaultWasDisabled
local landingUntil = 0
local jumpUntil = 0
local smoothedSpeed = 0
local ready = false
local contact=require(script.Parent:WaitForChild("MotionStack"))
local fallSpeed = 0
local HARD_LANDING_SPEED = 65
local FALL_ANIMATION_SPEED = 40
local FALL_ANIMATION_DROP = 5
local LEDGE_FALL_DROP = 2
local LEDGE_FALL_SPEED = 20
local HARD_LANDING_DROP = 10
local groundedY
local departureY
local voluntaryJump = false

local function stopAim(fade)
	for name,track in pairs(aimTracks) do
		if aimWeights[name] then
			track:Stop(fade or config.FadeTime)
			aimWeights[name]=nil
		end
	end
	aimDominant=nil
	aimWasMoving=false
end

local function cleanup(restoreDefault)
	stopAim(0)
	for _,track in pairs(aimTracks) do track:Destroy() end
	table.clear(aimTracks)
	table.clear(aimWeights)
	ready = false
	fallSpeed = 0
	voluntaryJump = false
	groundedY, departureY = nil, nil
	if humanoid then humanoid:SetAttribute("SMHardLandingUntil", 0) end
	if muteConnection then muteConnection:Disconnect(); muteConnection = nil end
	for _, connection in ipairs(markerConnections) do connection:Disconnect() end
	table.clear(markerConnections)
	if stateConnection then stateConnection:Disconnect(); stateConnection = nil end
	if deathConnection then deathConnection:Disconnect(); deathConnection = nil end
	if animateConnection then animateConnection:Disconnect(); animateConnection = nil end
	for _, track in pairs(tracks) do
		track:Stop(0)
		track:Destroy()
	end
	table.clear(tracks)
	if restoreDefault and defaultAnimate and defaultAnimate.Parent then
		defaultAnimate.Disabled = defaultWasDisabled
	end
	defaultAnimate = nil
	current = nil
	currentName = nil
end

local function play(name, rate)
	if aimWasMoving then stopAim() end
	if humanoid and humanoid:GetAttribute("SMRagdolled") == true then return end
	local track = tracks[name]
	if not track then return end
	if current ~= track then
		if current then current:Stop(config.FadeTime) end
		current = track
		currentName = name
		track:Play(config.FadeTime, 1, rate or 1)
	elseif track.IsPlaying then
		track:AdjustSpeed(rate or 1)
	elseif track.Looped then
		track:Play(config.FadeTime, 1, rate or 1)
	end
end

local aimSources={
	Forward="Walk", Backward="Walk",
	Left="AimStrafeLeft", Right="AimStrafeRight",
	CrouchForward="CrouchWalk", CrouchBackward="CrouchWalk",
	CrouchLeft="AimCrouchStrafeLeft", CrouchRight="AimCrouchStrafeRight",
}
local function loadAimTracks(animator,model)
	for name,source in pairs(aimSources) do
		local entry=config[source]
		if not entry then continue end
		local animation=Instance.new("Animation")
		animation.AnimationId="rbxassetid://"..entry.Id
		local ok,track=pcall(function() return animator:LoadAnimation(animation) end)
		animation:Destroy()
		if ok and track then
			track.Looped=true
			track.Priority=Enum.AnimationPriority.Movement
			aimTracks[name]=track
			local directionName=name
			for _,foot in ipairs({"LeftFoot","RightFoot"}) do
				local contactFoot=foot
				table.insert(markerConnections,track:GetMarkerReachedSignal(contactFoot.."step"):Connect(function()
					if not ready or not aimWasMoving or aimDominant~=directionName or not aimWeights[directionName] then return end
					if not humanoid or humanoid.Health<=0 or humanoid:GetAttribute("SMRagdolled")==true or not Weapon.IsAiming() or not Input.CanLook() then return end
					if humanoid.MoveDirection.Magnitude<=.05 or humanoid.FloorMaterial==Enum.Material.Air then return end
					local now=os.clock()
					if humanoid:GetAttribute("SMPackedSteps") or not contact.claimStep(now) then return end
					footsteps.Play(model,contactFoot,false)
				end))
			end
		else
			warn("[AimLocomotion] Optional clip failed:",name)
		end
	end
end

local function aimTrackReady(name)
	local track=aimTracks[name]
	return track and track.Length>0
end

local function updateAim(dt,horizontal)
	if not Weapon.IsAiming() or not Input.CanLook() or humanoid.MoveDirection.Magnitude<=.05 or horizontal<.35 then
		return false
	end
	local direction=root.CFrame:VectorToObjectSpace(humanoid.MoveDirection)
	local crouched=humanoid:GetAttribute("SMCrouched")==true
	local forward=-direction.Z
	local side=direction.X
	local longitudinal=crouched and (forward<-.05 and "CrouchBackward" or "CrouchForward") or (forward<0 and "Backward" or "Forward")
	if not aimTrackReady(longitudinal) then return false end
	local weights={}
	local lateral=crouched and (side<0 and "CrouchLeft" or "CrouchRight") or (side<0 and "Left" or "Right")
	local sum=math.abs(forward)+math.abs(side)
	if sum<.001 then return false end
	if aimTrackReady(lateral) then
		weights[longitudinal]=math.abs(forward)/sum
		weights[lateral]=math.abs(side)/sum
	else
		weights[longitudinal]=1
	end
	if current then current:Stop(config.FadeTime);current=nil;currentName=nil end
	aimWasMoving=true
	-- Keep the previous dominant track near diagonal ties to prevent marker ownership flicker.
	local best,bestWeight=longitudinal,weights[longitudinal] or 0
	for _,name in ipairs({"Forward","Backward","Left","Right","CrouchForward","CrouchBackward","CrouchLeft","CrouchRight"}) do
		local weight=weights[name] or 0
		if weight>bestWeight then best,bestWeight=name,weight end
	end
	if not aimDominant or (weights[aimDominant] or 0)<.015 or bestWeight-(weights[aimDominant] or 0)>.08 then
		aimDominant=best
	end
	-- Synchronize newly introduced directions to the current cycle before fading in.
	local phase=0
	local strongest=0
	for name,weight in pairs(aimWeights) do
		local track=aimTracks[name]
		if track and track.IsPlaying and track.Length>0 and weight>strongest then
			strongest=weight
			phase=track.TimePosition/track.Length
			if name=="Backward" or name=="CrouchBackward" then phase=1-phase end
		end
	end
	for name,track in pairs(aimTracks) do
		local weight=weights[name] or 0
		if weight>.015 then
			local entry=config[aimSources[name]]
			local reverse=name=="Backward" or name=="CrouchBackward"
			local rate=math.clamp(smoothedSpeed/entry.ReferenceSpeed*(entry.PlaybackMultiplier or 1),.05,entry.MaxPlaybackRate or 1.8)
			if reverse then rate=-rate end
			if not aimWeights[name] or not track.IsPlaying then
				track:Play(config.FadeTime,weight,rate)
				track.TimePosition=math.clamp((reverse and 1-phase or phase)*track.Length,0,math.max(0,track.Length-.001))
			elseif math.abs(weight-aimWeights[name])>.015 then
				track:AdjustWeight(weight,.12)
			end
			track:AdjustSpeed(rate)
			aimWeights[name]=weight
		elseif aimWeights[name] then
			track:Stop(config.FadeTime)
			aimWeights[name]=nil
		end
	end
	return true
end

local function bind(model)
	generation += 1
	local token = generation
	cleanup(true)
	character = model
	humanoid, root = nil, nil
	local h = model:WaitForChild("Humanoid", 10)
	local r = model:WaitForChild("HumanoidRootPart", 10)
	if token ~= generation or player.Character ~= model or not h or not r then return end
	humanoid, root = h, r
	local animator = h:WaitForChild("Animator", 10)
	if token ~= generation or player.Character ~= model then return end
	if not animator then
		warn("[Animation] Server Animator missing")
		return
	end

	local loaded = {}
	for _, name in ipairs({"Idle", "Walk", "Sprint", "Jump", "Fall", "Land", "Climb", "CrouchIdle", "CrouchWalk"}) do
		local entry = config[name]
		local animation = Instance.new("Animation")
		animation.AnimationId = "rbxassetid://" .. entry.Id
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		animation:Destroy()
		if not ok then
			warn("[Animation] Failed to load", name, track)
			for _, item in pairs(loaded) do item:Destroy() end
			return
		end
		track.Looped = entry.Loop
		track.Priority = entry.Priority
		loaded[name] = track
	end

	if token ~= generation or player.Character ~= model then
		for _, track in pairs(loaded) do track:Destroy() end
		return
	end

	local deadline = os.clock() + 12
	repeat
		local allLoaded = true
		for _, track in pairs(loaded) do
			if track.Length <= 0 then allLoaded = false; break end
		end
		if allLoaded then break end
		task.wait(0.1)
	until os.clock() >= deadline or token ~= generation

	if token ~= generation or player.Character ~= model then
		for _, track in pairs(loaded) do track:Destroy() end
		return
	end
	for name, track in pairs(loaded) do
		if track.Length <= 0 then
			warn("[Animation] Asset unavailable:", name, config[name].Id)
			for _, item in pairs(loaded) do item:Destroy() end
			return
		end
	end

	tracks = loaded
	loadAimTracks(animator,model)
	footsteps.Prepare(model)
	muteConnection = footsteps.MuteDefault(model)
	for _, name in ipairs({"Walk", "Sprint", "CrouchWalk"}) do
		local track = tracks[name]
		for _, foot in ipairs({"LeftFoot", "RightFoot"}) do
			table.insert(markerConnections, track:GetMarkerReachedSignal(foot .. "step"):Connect(function()
				local gui = player.PlayerGui:FindFirstChild("Wardrobe")
				if ready and current == track and not aimWasMoving and not Input.IsInventoryOpen() and not (gui and gui.Enabled) then
					local now = os.clock()
					if humanoid:GetAttribute("SMPackedSteps") or not contact.claimStep(now) then return end
					footsteps.Play(model, foot, false)
				end
			end))
		end
	end
	local function disableAnimate(instance)
		if instance.Name ~= "Animate" or not instance:IsA("LocalScript") then return end
		defaultAnimate = instance
		defaultWasDisabled = instance.Disabled
		instance.Disabled = true
	end
	animateConnection = model.ChildAdded:Connect(disableAnimate)
	local animate = model:FindFirstChild("Animate")
	if animate then disableAnimate(animate) end
	for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
		if track.Priority == Enum.AnimationPriority.Core or track.Priority.Value <= Enum.AnimationPriority.Movement.Value then
			track:Stop(config.FadeTime)
		end
	end

	landingUntil = 0
	jumpUntil = 0
	groundedY = r.Position.Y
	departureY = nil
	smoothedSpeed = 0
	stateConnection = h.StateChanged:Connect(function(previousState, state)
		if state == Enum.HumanoidStateType.Jumping then
			voluntaryJump = true
			departureY = groundedY or r.Position.Y
			fallSpeed = 0
			landingUntil = 0
			jumpUntil = os.clock() + math.clamp(tracks.Jump.Length, 0.12, 0.35)
			play("Jump")
		elseif state == Enum.HumanoidStateType.Freefall then
			if not departureY then
				fallSpeed = 0
				voluntaryJump = previousState == Enum.HumanoidStateType.Jumping
				departureY = groundedY or r.Position.Y
			end
			fallSpeed = math.max(fallSpeed, -r.AssemblyLinearVelocity.Y)
		elseif state == Enum.HumanoidStateType.Landed then
			local impactSpeed = math.clamp(math.max(fallSpeed, -r.AssemblyLinearVelocity.Y), 0, 160)
			local drop = math.max(0, (departureY or r.Position.Y) - r.Position.Y)
			departureY = nil
			groundedY = r.Position.Y
			fallSpeed = 0
			voluntaryJump = false
			h:SetAttribute("SMLandingImpactSpeed", impactSpeed)
			h:SetAttribute("SMLandingDrop", drop)
			h:SetAttribute("SMLandingSequence", (h:GetAttribute("SMLandingSequence") or 0) + 1)
			if impactSpeed >= 12 then
				footsteps.Play(model, "HumanoidRootPart", true, false, impactSpeed)
			end
			jumpUntil = 0
			local hard = drop >= HARD_LANDING_DROP and impactSpeed >= HARD_LANDING_SPEED
			if hard then
				landingUntil = os.clock() + math.min(tracks.Land.Length, 0.55)
				h:SetAttribute("SMHardLandingUntil", landingUntil)
				play("Land")
			else
				landingUntil = 0
			end
		elseif state ~= Enum.HumanoidStateType.Jumping and (h.FloorMaterial ~= Enum.Material.Air or state == Enum.HumanoidStateType.Swimming or state == Enum.HumanoidStateType.Climbing or state == Enum.HumanoidStateType.Seated) then
			fallSpeed = 0
			voluntaryJump = false
			departureY = nil
		end
	end)
	deathConnection = h.Died:Connect(function()
		cleanup(false)
	end)
	ready = true
	print("[Animation] Controller ready: 9 base clips loaded; optional aiming locomotion initialized")
end

RunService.PreSimulation:Connect(function()
	if not ready or character ~= player.Character or not humanoid or not root or humanoid.Health <= 0 then return end
	local state = humanoid:GetState()
	local airborne = state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping or (state == Enum.HumanoidStateType.Running and humanoid.FloorMaterial == Enum.Material.Air)
	if airborne then
		if not departureY then
			departureY = groundedY or root.Position.Y
			voluntaryJump = state == Enum.HumanoidStateType.Jumping
			fallSpeed = 0
		end
		fallSpeed = math.max(fallSpeed, -root.AssemblyLinearVelocity.Y)
	elseif humanoid.FloorMaterial ~= Enum.Material.Air then
		groundedY = root.Position.Y
	end
end)

RunService.Heartbeat:Connect(function(dt)
	if not ready or character ~= player.Character or not humanoid or not root or humanoid.Health <= 0 then return end
	local state = humanoid:GetState()
	local now = os.clock()
	local velocity = root.AssemblyLinearVelocity
	local horizontal = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	smoothedSpeed += (horizontal - smoothedSpeed) * (1 - math.exp(-15 * dt))

	local resolved = CharacterState.Resolve(humanoid, false, now)
	if CharacterState.SuspendsAnimation(resolved) or humanoid:GetAttribute("SMProne") then
		stopAim()
		if current then current:Stop(config.FadeTime); current = nil; currentName = nil end
	elseif state == Enum.HumanoidStateType.Climbing then
		play("Climb", math.clamp(math.abs(velocity.Y) / config.Climb.ReferenceSpeed, 0, 2))
	elseif state == Enum.HumanoidStateType.Jumping then
		play("Jump")
	elseif state == Enum.HumanoidStateType.Freefall or (resolved == "Airborne" and state == Enum.HumanoidStateType.Running) then
		if not departureY then departureY = groundedY or root.Position.Y end
		fallSpeed = math.max(fallSpeed, -velocity.Y)
		local drop = math.max(0, departureY - root.Position.Y)
		local minDrop = voluntaryJump and FALL_ANIMATION_DROP or LEDGE_FALL_DROP
		local minSpeed = voluntaryJump and FALL_ANIMATION_SPEED or LEDGE_FALL_SPEED
		if currentName == "Fall" or (drop >= minDrop and fallSpeed >= minSpeed and velocity.Y < 0) then
			if currentName ~= "Fall" then
				print("[Animation] Fall triggered:", math.round(drop), "studs;", math.round(fallSpeed), "studs/s; clip length", tracks.Fall.Length)
			end
			play("Fall")
		elseif voluntaryJump then
			local track = tracks.Jump
			if currentName ~= "Jump" then
				play("Jump")
			elseif track.IsPlaying and track.TimePosition >= math.max(0, track.Length - 0.08) then
				track:AdjustSpeed(0)
			end
		elseif currentName == "Fall" then
			play("Fall")
		end
	elseif now < landingUntil and (resolved == "Recovering" or (smoothedSpeed < 1.5 and humanoid.MoveDirection.Magnitude < 0.05)) then
		play("Land")
	else
		landingUntil = 0
		local gui = player.PlayerGui:FindFirstChild("Wardrobe")
		local wardrobeOpen = (gui and gui:IsA("ScreenGui") and gui.Enabled) or Input.IsInventoryOpen()
		local target = humanoid:GetAttribute("SMTargetSpeed") or 0
		local moving = target > 0 and humanoid.MoveDirection.Magnitude > 0.05
		if resolved=="Grounded" and not wardrobeOpen and moving and updateAim(dt,horizontal) then return end
		if aimWasMoving then stopAim() end
		local locomotion = currentName == "Walk" or currentName == "Sprint"
		local desiredRun = target >= config.RunThreshold
		if not moving and locomotion then desiredRun = currentName == "Sprint" end
		if humanoid:GetAttribute("SMCrouched") == true and not wardrobeOpen then
			if not moving or horizontal < 0.35 then
				play("CrouchIdle")
			else
				play("CrouchWalk", math.clamp(smoothedSpeed / config.CrouchWalk.ReferenceSpeed * config.CrouchWalk.PlaybackMultiplier, 0.05, 1.5))
			end
		elseif wardrobeOpen or (not moving and (horizontal < 2 or humanoid.WalkSpeed < 2)) or (moving and horizontal < 0.35 and humanoid.WalkSpeed > 3) then
			play("Idle")
		elseif desiredRun then
			play("Sprint", math.clamp((moving and smoothedSpeed or horizontal) / config.Sprint.ReferenceSpeed, 0.05, 1.5))
		else
			play("Walk", math.clamp((moving and smoothedSpeed or horizontal) / config.Walk.ReferenceSpeed, 0.05, 1.8))
		end
	end
end)

player.CharacterRemoving:Connect(function(model)
	if character ~= model then return end
	generation += 1
	cleanup(false)
	character, humanoid, root = nil, nil, nil
end)

player.CharacterAdded:Connect(bind)
if player.Character then task.spawn(bind, player.Character) end
