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
	task.spawn(load,animator,"PistolAim",token,model)
	task.spawn(load,animator,"PistolAimCrouch",token,model)
	task.spawn(load,animator,"PistolShoot",token,model)
end

RunService.Heartbeat:Connect(function()
	if not humanoid or character~=player.Character then return end
	local grounded=CharacterState.Resolve(humanoid,false,os.clock())=="Grounded"
	local shouldPlay=grounded and Input.CanLook() and Weapon.IsAiming()
		and player:GetAttribute("SMHeldKind")=="Pistol"
		and (player:GetAttribute("SMHeldId") or "")~=""
		and character:FindFirstChild("SMHeldItem")~=nil
	local shooting=tracks.PistolShoot
	if shooting and shooting.IsPlaying and (not shouldPlay or humanoid:GetAttribute("SMCrouched")==true) then shooting:Stop(.06) end
	local desired
	if shouldPlay then
		local crouched=humanoid:GetAttribute("SMCrouched")==true
		desired=tracks[crouched and "PistolAimCrouch" or "PistolAim"]
		-- Never fall back to the standing pose when crouched.
		if desired and desired.Length<=0 then desired=nil end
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
	if shooter~=player or player:GetAttribute("SMHeldId")~=id or not humanoid or not Weapon.IsAiming() or not Input.CanLook() then return end
	-- The standing shoot clip has torso keys; preserve the validated crouched pose.
	if humanoid:GetAttribute("SMCrouched")==true then return end
	local track=tracks.PistolShoot
	local profile=Profiles[key]
	if not profile or not track or track.Length<=0 then return end
	track:Stop(0)
	track:Play(.025,1,math.max(1,track.Length/profile.FireInterval))
end)
player.CharacterRemoving:Connect(function(model) if character==model then cleanup() end end)
player.CharacterAdded:Connect(bind)
if player.Character then task.spawn(bind,player.Character) end
