local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer
local Input=require(script.Parent:WaitForChild("InputController"))
local Weapon=require(script.Parent:WaitForChild("WeaponState"))
local CharacterState=require(script.Parent:WaitForChild("CharacterState"))
local Config=require(RS:WaitForChild("AnimationConfig"))
local Profiles=require(RS:WaitForChild("WeaponDefinitions"))
local fireRemote=RS:WaitForChild("SMWeaponFire")
local character,humanoid
local tracks={}
local active
local generation=0
local FADE=.18

local function stop()
	if active then active:Stop(FADE) end
	active=nil
end

local function cleanup()
	generation+=1
	active=nil
	for _,track in pairs(tracks) do track:Stop(0);track:Destroy() end
	table.clear(tracks)
	character=nil;humanoid=nil
end

local function load(animator,name,token,model)
	local entry=Config[name]
	if not entry then warn("[WeaponAnimation] Missing configuration:",name);return end
	local animation=Instance.new("Animation")
	animation.AnimationId="rbxassetid://"..entry.Id
	local ok,track=pcall(function() return animator:LoadAnimation(animation) end)
	animation:Destroy()
	if not ok then warn("[WeaponAnimation] Load failed:",name,track);return end
	if token~=generation or player.Character~=model then track:Destroy();return end
	track.Looped=entry.Loop
	track.Priority=entry.Priority
	tracks[name]=track
	local deadline=os.clock()+10
	while token==generation and track.Length<=0 and os.clock()<deadline do task.wait(.1) end
	if token~=generation then return end
	if track.Length<=0 then
		warn("[WeaponAnimation] Asset unavailable:",name,entry.Id)
		tracks[name]=nil
		track:Destroy()
	else
		print("[WeaponAnimation] Ready:",name)
	end
end

local function bind(model)
	cleanup()
	character=model
	local token=generation
	local h=model:WaitForChild("Humanoid",10)
	local animator=h and h:WaitForChild("Animator",10)
	if token~=generation or player.Character~=model or not animator then return end
	humanoid=h
	for _,name in ipairs({"PistolAim","PistolAimCrouch","PistolShoot","PistolLowReady","PistolLowReadyCrouch","PistolSprint","PistolShootCrouch"}) do
		task.spawn(load,animator,name,token,model)
	end
end

local function ready(name)
	local track=tracks[name]
	return track and track.Length>0 and track or nil
end

RunService.Heartbeat:Connect(function()
	if not humanoid or character~=player.Character then return end
	local state=CharacterState.Resolve(humanoid,false,os.clock())
	local grounded=state=="Grounded"
	local crouched=humanoid:GetAttribute("SMCrouched")==true
	local held=(grounded or state=="Airborne" or state=="Jumping") and not humanoid:GetAttribute("SMProne") and player:GetAttribute("SMHeldWeaponProfile")~="revolver_heavy" and player:GetAttribute("SMHeldKind")=="Pistol"
		and (player:GetAttribute("SMHeldId") or "")~=""
		and character:FindFirstChild("SMHeldItem")~=nil
		and not player:GetAttribute("SMWeaponTransition")
	local aiming=grounded and held and Input.CanLook() and Weapon.IsAiming()
	for _,name in ipairs({"PistolShoot","PistolShootCrouch"}) do
		local shooting=tracks[name]
		if shooting and shooting.IsPlaying and (not aiming or (name=="PistolShootCrouch")~=crouched) then shooting:Stop(.06) end
	end
	local desired
	if held then
		if aiming then
			desired=ready(crouched and "PistolAimCrouch" or "PistolAim")
		elseif grounded and not crouched and player:GetAttribute("SMWeaponState")=="Sprint" and humanoid.MoveDirection.Magnitude>.05 then
			desired=ready("PistolSprint")
		else
			desired=ready(crouched and "PistolLowReadyCrouch" or "PistolLowReady")
		end
	end
	if desired~=active then
		stop()
		if desired then
			desired:Play(FADE,1,1)
			active=desired
		end
	elseif desired and not desired.IsPlaying then
		desired:Play(FADE,1,1)
	end
end)
fireRemote.OnClientEvent:Connect(function(shooter,id,key)
	if key=="revolver_heavy" or humanoid and humanoid:GetAttribute("SMProne") then return end
	if shooter~=player or player:GetAttribute("SMHeldId")~=id or not humanoid or not Weapon.IsAiming() or not Input.CanLook() or player:GetAttribute("SMWeaponTransition") then return end
	local track=ready(humanoid:GetAttribute("SMCrouched")==true and "PistolShootCrouch" or "PistolShoot")
	local profile=Profiles[key]
	if not profile or not track then return end
	track:Stop(0)
	track:Play(.025,1,math.max(1,track.Length/profile.FireInterval))
end)
player.CharacterRemoving:Connect(function(model) if character==model then cleanup() end end)
player.CharacterAdded:Connect(bind)
if player.Character then task.spawn(bind,player.Character) end
