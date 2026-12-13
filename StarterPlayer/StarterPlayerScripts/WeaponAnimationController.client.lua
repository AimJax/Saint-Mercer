local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer
local Input=require(script.Parent:WaitForChild("InputController"))
local Weapon=require(script.Parent:WaitForChild("WeaponState"))
local CharacterState=require(script.Parent:WaitForChild("CharacterState"))
local Config=require(RS:WaitForChild("AnimationConfig"))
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
	track.Looped=true
	track.Priority=Enum.AnimationPriority.Action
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
end

RunService.Heartbeat:Connect(function()
	if not humanoid or character~=player.Character then return end
	local grounded=CharacterState.Resolve(humanoid,false,os.clock())=="Grounded"
	local shouldPlay=grounded and Input.CanLook() and Weapon.IsAiming()
		and player:GetAttribute("SMHeldKind")=="Pistol"
		and (player:GetAttribute("SMHeldId") or "")~=""
		and character:FindFirstChild("SMHeldItem")~=nil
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
player.CharacterRemoving:Connect(function(model) if character==model then cleanup() end end)
player.CharacterAdded:Connect(bind)
if player.Character then task.spawn(bind,player.Character) end
