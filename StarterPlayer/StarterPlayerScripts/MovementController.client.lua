local Crawl=require(game.ReplicatedStorage:WaitForChild("CrawlConfig"))
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = require(script.Parent:WaitForChild("InputController"))
local Weapon = require(script.Parent:WaitForChild("WeaponState"))
local CharacterState = require(script.Parent:WaitForChild("CharacterState"))
local Stamina = require(script.Parent:WaitForChild("StaminaController"))

local riseRemote=game.ReplicatedStorage:WaitForChild("SMCrouchRequest")
local nextRise=0
local crawlParams=RaycastParams.new()
crawlParams.RespectCanCollide=true
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local WALK_SPEED = 7
local JOG_SPEED = 14
local SPRINT_SPEED = 22
local ACCELERATION = 56
local DECELERATION = 70
local TURN_RESPONSE = 14
local turnSign=1
local travelVelocity=Vector3.zero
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
	crawlParams.FilterDescendantsInstances={model}
	nextRise=0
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
	travelVelocity=Vector3.zero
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
	local crouched = humanoid:GetAttribute("SMCrouched") == true
	local fight=humanoid:GetAttribute("SMFightSpeed")
	local canJump = not humanoid:GetAttribute("SMPunching") and not crouched and requestedJump and CharacterState.CanJump(state, humanoid) and Input.CanLook() and now - lastJumpAt >= JUMP_COOLDOWN and Stamina.TryJump()
	humanoid.Jump = canJump
	if canJump then lastJumpAt = os.clock() end
	if CharacterState.BlocksMovement(state) then
		humanoid:SetAttribute("SMTargetSpeed", 0)
		speed = 0
		lastDirection = Vector3.zero
		travelVelocity=Vector3.zero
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
	local raw=direction
	local halted=false
	if prone and direction.Magnitude>.05 then
		-- Test proposed travel, including braking distance. Keep tangent
		-- motion along a wall and leave retreat available at contact.
		local advance=.12+math.min(dt,.1)*Crawl.Speed
		local hit=Crawl.blocker(humanoid,root,root.CFrame+direction*advance,crawlParams)
		if hit and direction:Dot(hit.Normal)<0 then
			local normal=Vector3.new(hit.Normal.X,0,hit.Normal.Z)
			if normal.Magnitude>.1 then
				normal=normal.Unit
				direction-=normal*direction:Dot(normal)
				halted=direction.Magnitude<.08 or Crawl.blocker(humanoid,root,root.CFrame+direction*advance,crawlParams)~=nil
				if halted then direction=Vector3.zero end
				humanoid:Move(direction,false)
			end
		end
	end
	if halted then speed=0 lastDirection=Vector3.zero travelVelocity=Vector3.zero end
	local moving = direction.Magnitude > 0.05
	local walking, sprinting = Input.GetGait()
	if crouched and sprinting and raw.Magnitude>.05 and state=="Grounded" and Input.CanLook()
		and Stamina.CanSprint() and not player:GetAttribute("SMWeaponTransition")
		and not player:GetAttribute("SMReloadEnd") and now>=nextRise then
		-- Idempotent request. Never predict standing or grant speed before approval.
		nextRise=now+.22
		riseRemote:FireServer(character,"SprintRise")
	end
	local crawlSpeed=humanoid:GetAttribute("SMCrawlSpeed") or Crawl.Speed
	local target = moving and (prone and crawlSpeed or crouched and 6 or sprinting and Stamina.CanSprint() and SPRINT_SPEED or walking and WALK_SPEED or JOG_SPEED) or 0
	local aiming=Weapon.IsAiming() and state=="Grounded" and Input.CanLook()
	if not crouched and humanoid:GetAttribute("SMRiseAt") then
		local age=workspace:GetServerTimeNow()-humanoid:GetAttribute("SMRiseAt")
		if age<.36 then target=math.min(target,4+18*math.clamp(age/.36,0,1)^2) end
	end
	if fight and state=="Grounded" and not crouched then
		aiming=true
		target=math.min(target,fight)
		speed=math.min(speed,fight+1)
	end
	if aiming then target=math.min(target,crouched and 4 or 6) end
	humanoid:SetAttribute("SMTargetSpeed", target)
	local rate = prone and (moving and Crawl.Acceleration or Crawl.Braking) or (target > speed and ACCELERATION or DECELERATION)
	speed = approach(speed, target, rate * math.min(dt, 0.1))
	if prone then
		speed=math.min(speed,crawlSpeed)
		if travelVelocity.Magnitude>crawlSpeed then travelVelocity=travelVelocity.Unit*crawlSpeed end
	end
	humanoid.WalkSpeed = speed

	if moving then
		-- Brake an actual reversal through zero instead of translating at full
		-- speed opposite the current stride. Straight-line response is unchanged.
		local desired=direction*speed
		if state=="Grounded" and travelVelocity:Dot(desired)<0 then
			local delta=desired-travelVelocity
			local cap=(prone and Crawl.Braking or DECELERATION)*math.min(dt,.1)
			travelVelocity+=delta.Unit*math.min(cap,delta.Magnitude)
			speed=math.min(speed,travelVelocity.Magnitude)
			humanoid.WalkSpeed=speed
			humanoid:Move(speed>.001 and travelVelocity.Unit or Vector3.zero,false)
		else
			travelVelocity=desired
		end
		lastDirection = direction
	elseif speed > 0.05 then
		travelVelocity=lastDirection*speed
		humanoid:Move(lastDirection, false)
	else
		lastDirection = Vector3.zero
		travelVelocity=Vector3.zero
	end

	if moving or aiming then
		local facing=aiming and workspace.CurrentCamera and workspace.CurrentCamera.CFrame.LookVector or direction
		local flat = Vector3.new(facing.X, 0, facing.Z)
		if flat.Magnitude > 0.05 then
			local look=root.CFrame.LookVector
			local angle=math.atan2(look:Cross(flat.Unit).Y,look:Dot(flat.Unit))
			-- Choose one consistent rotation direction at an exact half turn.
			if math.abs(angle)>3.1 then angle=turnSign*math.abs(angle)
			elseif math.abs(angle)>.04 then turnSign=math.sign(angle) end
			local limit=math.rad(prone and not aiming and 260 or 620)*dt
			local yaw=math.clamp(angle*(1-math.exp(-TURN_RESPONSE*dt)),-limit,limit)
			local nextFrame=CFrame.new(root.Position)*CFrame.Angles(0,yaw,0)*root.CFrame.Rotation
			if not prone or math.abs(yaw)<.0001 or not Crawl.blocker(humanoid,root,nextFrame,crawlParams) then
				root.CFrame=nextFrame
			end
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
