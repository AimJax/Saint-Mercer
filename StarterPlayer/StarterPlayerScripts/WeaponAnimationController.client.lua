local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer
local Input=require(script.Parent:WaitForChild("InputController"))
local Weapon=require(script.Parent:WaitForChild("WeaponState"))
local CharacterState=require(script.Parent:WaitForChild("CharacterState"))
local Config=require(RS:WaitForChild("AnimationConfig"))
local character,humanoid,track
local generation=0
local active=false
local FADE=.18

local function stop()
	if active and track then track:Stop(FADE) end
	active=false
end

local function cleanup()
	generation+=1
	stop()
	if track then track:Stop(0);track:Destroy() end
	track=nil;character=nil;humanoid=nil
end

local function bind(model)
	cleanup()
	character=model
	local token=generation
	local h=model:WaitForChild("Humanoid",10)
	local animator=h and h:WaitForChild("Animator",10)
	if token~=generation or player.Character~=model or not animator then return end
	humanoid=h
	-- Only use a published arms-only clip, never a full-body animation at Action priority.
	local entry=Config.PistolAimUpperBody
	if not entry then
		warn("[WeaponAnimation] Waiting for published upper-body pistol aim asset")
		return
	end
	local animation=Instance.new("Animation")
	animation.AnimationId="rbxassetid://"..entry.Id
	local ok,result=pcall(function() return animator:LoadAnimation(animation) end)
	animation:Destroy()
	if not ok then warn("[WeaponAnimation] Pistol aim load failed:",result);return end
	if token~=generation or player.Character~=model then result:Destroy();return end
	result.Looped=true
	result.Priority=Enum.AnimationPriority.Action
	track=result
	local deadline=os.clock()+10
	while token==generation and result.Length<=0 and os.clock()<deadline do task.wait(.1) end
	if token~=generation then return end
	if result.Length<=0 then
		warn("[WeaponAnimation] Pistol aim asset unavailable:",entry.Id)
		result:Destroy();track=nil
	else
		print("[WeaponAnimation] Pistol upper-body layer ready")
	end
end

RunService.Heartbeat:Connect(function()
	if not track or track.Length<=0 or not humanoid or character~=player.Character then return end
	local grounded=CharacterState.Resolve(humanoid,false,os.clock())=="Grounded"
	local shouldPlay=grounded and Input.CanLook() and Weapon.IsAiming()
		and player:GetAttribute("SMHeldKind")=="Pistol"
		and (player:GetAttribute("SMHeldId") or "")~=""
		and character:FindFirstChild("SMHeldItem")~=nil
	if shouldPlay then
		if not active or not track.IsPlaying then
			track:Play(FADE,1,1)
			active=true
		end
	else
		stop()
	end
end)
player.CharacterRemoving:Connect(function(model) if character==model then cleanup() end end)
player.CharacterAdded:Connect(bind)
if player.Character then task.spawn(bind,player.Character) end
