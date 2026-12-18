local Bind=require(game:GetService("ReplicatedStorage"):WaitForChild("MercerBindings"))
local Stack=require(script.Parent:WaitForChild("MotionStack"))
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local Debris=game:GetService("Debris")
local TweenService=game:GetService("TweenService")
local fxRandom=Random.new()
local player=Players.LocalPlayer
local Input=require(script.Parent:WaitForChild("InputController"))
local Weapon=require(script.Parent:WaitForChild("WeaponState"))
local Layout=require(script.Parent:WaitForChild("MobileHUDLayout"))
local State=require(script.Parent:WaitForChild("CharacterState"))
local Profiles=require(RS:WaitForChild("WeaponDefinitions"))
local remote=RS:WaitForChild("SMWeaponFire")
local G=require(RS:WaitForChild("CombatGeometry"))
local Sampler=require(RS.MotionSampler)
local localFlash
local function pointAt(camera,range)
	local ray=camera:ViewportPointToRay(camera.ViewportSize.X/2,camera.ViewportSize.Y/2)
	local hit=G.cast(ray.Origin,ray.Direction*range,{player.Character})
	return hit and hit.Position or ray.Origin+ray.Direction*range
end
local gui=Instance.new("ScreenGui")
gui.Name="SMFireControls";gui.ResetOnSpawn=false;gui.ScreenInsets=Enum.ScreenInsets.None;gui.DisplayOrder=6;gui.Parent=player:WaitForChild("PlayerGui")
local fire=Instance.new("TextButton")
fire.Name="Fire";fire.AnchorPoint=Vector2.new(1,1);fire.Position=UDim2.new(1,-24,.57,0);fire.Size=UDim2.fromOffset(64,52)
fire.BackgroundColor3=Color3.fromRGB(58,65,57);fire.TextColor3=Color3.fromRGB(230,230,220);fire.Font=Enum.Font.GothamMedium;fire.TextSize=13;fire.Text="FIRE";fire.Visible=false;fire.Parent=gui
local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,4);corner.Parent=fire
-- Keep reticle in full viewport, but touch controls in safe-area coordinates.
local touchGui=Instance.new("ScreenGui")
touchGui.Name="SMFireTouch";touchGui.ResetOnSpawn=false;touchGui.DisplayOrder=6
touchGui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets;touchGui.ClipToDeviceSafeArea=true;touchGui.Parent=gui.Parent
fire.Parent=touchGui
local function layout() Layout.Place(touchGui,fire,"Fire");Layout.Style(fire,false);fire.Text="FIRE";fire.TextSize=11 end
touchGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()
local reticle=Instance.new("Frame")
reticle.Name="Reticle";reticle.AnchorPoint=Vector2.new(.5,.5);reticle.Position=UDim2.fromScale(.5,.5);reticle.Size=UDim2.fromOffset(4,4);reticle.BorderSizePixel=0;reticle.BackgroundColor3=Color3.fromRGB(235,235,225);reticle.Visible=false;reticle.Parent=gui
local round=Instance.new("UICorner");round.CornerRadius=UDim.new(1,0);round.Parent=reticle
-- Preallocated local voices avoid allocation and network latency on the trigger path.
local SoundService=game:GetService("SoundService")
local audioRandom=Random.new()
local voices={}
local function configureVoice(sound,profile,localShot)
	sound.SoundId="rbxassetid://"..profile.GunshotSoundId
	sound.Volume=localShot and profile.LocalGunshotVolume or profile.GunshotVolume
	sound.Looped=false
	local eq=Instance.new("EqualizerSoundEffect")
	eq.LowGain=profile.GunshotBass;eq.MidGain=profile.GunshotMid or 0;eq.HighGain=profile.GunshotHigh or 0;eq.Parent=sound
end
for key,profile in pairs(Profiles) do
	if profile.GunshotSoundId then
		local pool={index=0,sounds={}}
		voices[key]=pool
		for i=1,(profile.FireMode=="Auto" and 4 or 2) do
			local sound=Instance.new("Sound")
			sound.Name="SMLocalGunshot_"..key
			configureVoice(sound,profile,true)
			sound.Parent=SoundService
			table.insert(pool.sounds,sound)
		end
	end
end
task.spawn(function()
	local assets={}
	for _,pool in pairs(voices) do for _,sound in ipairs(pool.sounds) do table.insert(assets,sound) end end
	local ok,err=pcall(function() game:GetService("ContentProvider"):PreloadAsync(assets) end)
	if not ok then warn("[WeaponAudio] Preload failed:",err) end
end)
local function playLocalGunshot(key)
	local pool=voices[key]
	if not pool then return end
	pool.index=pool.index%#pool.sounds+1
	local sound=pool.sounds[pool.index]
	sound:Stop()
	sound.TimePosition=0
	sound.PlaybackSpeed=Profiles[key].Pitch*audioRandom:NextNumber(.97,1.03)
	SoundService:PlayLocalSound(sound)
end
local function playRemoteGunshot(profile,origin)
	if not profile.GunshotSoundId then return end
	local camera=workspace.CurrentCamera
	if camera and (camera.CFrame.Position-origin).Magnitude>profile.GunshotMaxDistance+10 then return end
	local holder=Instance.new("Part")
	holder.Name="SMGunshotAudio";holder.Size=Vector3.one*.05;holder.CFrame=CFrame.new(origin)
	holder.Transparency=1;holder.Anchored=true;holder.CanCollide=false;holder.CanTouch=false;holder.CanQuery=false;holder.CastShadow=false
	holder.Parent=workspace
	local sound=Instance.new("Sound")
	sound.Name="Gunshot";configureVoice(sound,profile,false)
	sound.RollOffMode=Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance=profile.GunshotMinDistance
	sound.RollOffMaxDistance=profile.GunshotMaxDistance
	sound.PlaybackSpeed=profile.Pitch*audioRandom:NextNumber(.97,1.03)
	sound.Parent=holder
	sound.Ended:Connect(function() holder:Destroy() end)
	Debris:AddItem(holder,8)
	sound:Play()
end

local feedback=require(script.Parent:WaitForChild("CombatFeedback")).mount(gui)
local sequence=0
local reload=fire:Clone()
reload.Name="Reload"
reload.Parent=touchGui
local function reloadLayout() Layout.Place(touchGui,reload,"Reload") end
reloadLayout()
touchGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(reloadLayout)
local magazine=Instance.new("Sound")
magazine.Name="SMReloadClick"
magazine.SoundId="rbxasset://sounds/action_jump_land.mp3"
magazine.Volume=.27
magazine.Parent=touchGui
player:GetAttributeChangedSignal("SMReloadEnd"):Connect(function()
	local finish=player:GetAttribute("SMReloadEnd")
	local profile=Profiles[player:GetAttribute("SMHeldWeaponProfile")]
	if not finish or not profile then return end
	local cylinder=profile.ReloadStyle=="Cylinder"
	for i,t in (cylinder and {.12,.41,.58,.75,.9} or {.16,.67,.88}) do
		task.delay(t*profile.ReloadTime,function()
			if player:GetAttribute("SMReloadEnd")~=finish then return end
			magazine.PlaybackSpeed=(cylinder and 2.2 or 1.6)+i*.08
			magazine:Stop()
			magazine:Play()
		end)
	end
end)
local function refill()
	local id=player:GetAttribute("SMHeldId")
	local profile=Profiles[player:GetAttribute("SMHeldWeaponProfile")]
	if not profile or not Input.CanLook() or player:GetAttribute("SMReloadEnd") or (player:GetAttribute("SMRounds") or 0)>=profile.Capacity then return end
	sequence+=1
	remote:FireServer(id,"Reload",sequence,workspace:GetServerTimeNow())
end
reload.Activated:Connect(refill)
local nextFire=0
local trigger
player:GetAttributeChangedSignal("SMHeldId"):Connect(function()
	trigger=nil
	local profile=Profiles[player:GetAttribute("SMHeldWeaponProfile")]
	if profile then nextFire=math.max(nextFire,os.clock()+profile.RaiseTime) end
end)
local function allowed()
	local char=player.Character
	local h=char and char:FindFirstChildOfClass("Humanoid")
	local profile=Profiles[player:GetAttribute("SMHeldWeaponProfile") or ""]
	return profile and char and char:FindFirstChild("SMHeldItem") and Input.CanLook() and Weapon.IsAiming() and State.Resolve(h,false,os.clock())=="Grounded",profile
end
local function request()
	local ok,profile=allowed()
	local camera=workspace.CurrentCamera
	local id=player:GetAttribute("SMHeldId")
	if not ok or not camera or not id or id=="" or os.clock()<nextFire then return end
	if player:GetAttribute("SMReloadEnd") or player:GetAttribute("SMWeaponTransition") then return end
	if (player:GetAttribute("SMRounds") or 0)<=0 then
		trigger=nil
		nextFire=os.clock()+.25
		magazine.PlaybackSpeed=2.65
		magazine:Play()
		refill()
		return
	end
	local root=player.Character:FindFirstChild("HumanoidRootPart")
	if not root or (root.AssemblyLinearVelocity*Vector3.new(1,0,1)).Magnitude>8 then return end
	nextFire=os.clock()+profile.FireInterval
	local key=player:GetAttribute("SMHeldWeaponProfile")
	local point=pointAt(camera,profile.Range)
	sequence+=1
	local timestamp=workspace:GetServerTimeNow()
	remote:FireServer(id,point,sequence,timestamp)
	playLocalGunshot(key)
	Weapon.Shot:Fire(player,id,key,sequence)
	localFlash(player,id,key,profile,point)
	if RunService:IsStudio() then player:SetAttribute("SMPredictedAt",timestamp) end
end
local function press(input)
	if trigger then return end
	local ok,p=allowed()
	if not ok then return end
	if p.FireMode=="Auto" then trigger=input end
	request()
end
UIS.InputEnded:Connect(function(input)
	if input==trigger or input.UserInputType==Bind.Fire then trigger=nil end
end)
UIS.WindowFocusReleased:Connect(function() trigger=nil end)
UIS.InputBegan:Connect(function(input,processed)
	if not processed and input.KeyCode==Bind.Reload then refill() end
	if not processed and not Input.IsTouch() and input.UserInputType==Bind.Fire then press(input) end
end)
fire.InputBegan:Connect(function(input)
	if input.UserInputType==Enum.UserInputType.Touch then press(input) end
end)
RunService.Heartbeat:Connect(function()
	local ok,profile=allowed()
	if trigger then
		if not ok or profile.FireMode~="Auto" or player:GetAttribute("SMReloadEnd") then trigger=nil
		else request() end
	end
	reticle.Visible=not not ok and not player:GetAttribute('SMReloadEnd')
	fire.Visible=not not ok and Input.IsTouch()
	local rounds=player:GetAttribute("SMRounds")
	reload.Visible=rounds~=nil and Input.IsTouch() and Input.CanLook()
	local untilTime=player:GetAttribute("SMReloadEnd")
	local label=untilTime and string.format("%.1f",math.max(0,untilTime-workspace:GetServerTimeNow())) or tostring(rounds or "")
	reload.Text=Bind.label(Bind.Reload).." "..label
	feedback.ammo.Text=not Input.IsTouch() and Input.CanLook() and rounds and (untilTime and "Reload  "..label or label.."  /  "..tostring(profile and profile.Capacity or "").."    "..Bind.label(Bind.Reload)) or ""
end)
player.CharacterRemoving:Connect(function() nextFire=0 end)
-- Cosmetic feedback only. No changes to server damage or shot trajectory.
local function visualPart(size,color,cf,lifetime)
	local p=Instance.new("Part")
	p.Name="SMShotEffect";p.Size=size;p.Color=color;p.Material=Enum.Material.Neon
	p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.CFrame=cf;p.Parent=workspace
	Debris:AddItem(p,lifetime)
	return p
end
local function particles(position,direction,material,distant)
	local anchor=visualPart(Vector3.new(.05,.05,.05),Color3.new(1,1,1),CFrame.lookAt(position,position+direction),.6)
	anchor.Transparency=1
	local emitter=Instance.new("ParticleEmitter")
	emitter.Rate=0;emitter.Texture="rbxasset://textures/particles/sparkles_main.dds"
	emitter.EmissionDirection=Enum.NormalId.Front;emitter.SpreadAngle=Vector2.new(45,45)
	emitter.Lifetime=NumberRange.new(.12,.35);emitter.Speed=NumberRange.new(2,7)
	emitter.Acceleration=Vector3.new(0,-12,0);emitter.Drag=4
	emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.09),NumberSequenceKeypoint.new(1,0)})
	emitter.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.1),NumberSequenceKeypoint.new(1,1)})
	local metal=material==Enum.Material.Metal or material==Enum.Material.DiamondPlate or material==Enum.Material.CorrodedMetal
	local wood=material==Enum.Material.Wood or material==Enum.Material.WoodPlanks
	emitter.Color=ColorSequence.new(metal and Color3.fromRGB(255,190,90) or wood and Color3.fromRGB(148,111,76) or Color3.fromRGB(174,168,154))
	emitter.LightEmission=metal and 1 or 0
	emitter.Parent=anchor;emitter:Emit(distant and 2 or metal and 9 or 5)
end
-- Aim and recoil share one additive layer, preserving the authored arm pose.
local impulses={}
local applied={}
local poseStates=setmetatable({},{__mode="k"})
local function removeOffsets()
	for joint,offset in pairs(applied) do
		if joint.Parent then joint.Transform=joint.Transform*offset:Inverse() end
	end
	table.clear(applied)
end
Stack.undo(5,removeOffsets)
-- Support both legacy R15 Motor6Ds and the newer AnimationConstraint rig.
local function jointFrames(joint)
	if joint:IsA("Motor6D") then
		return joint.Part0,joint.C0,joint.C1
	end
	local a0,a1=joint.Attachment0,joint.Attachment1
	if a0 and a1 and a0.Parent:IsA("BasePart") and a1.Parent:IsA("BasePart") then
		return a0.Parent,a0.CFrame,a1.CFrame
	end
end
local reported=setmetatable({},{__mode="k"})
local jointNames={RightShoulder=true,LeftShoulder=true,RightElbow=true,RightWrist=true}
local function getRig(char,state)
	local rig=state.rig
	if rig then
		local valid=true
		for name in pairs(jointNames) do
			if not rig[name] or not rig[name]:IsDescendantOf(char) or not jointFrames(rig[name]) then valid=false;break end
		end
		if valid then return rig end
		state.rig=nil
	end
	if os.clock()<(state.nextSearch or 0) then return end
	state.nextSearch=os.clock()+.5
	rig={}
	for _,j in ipairs(char:GetDescendants()) do
		if jointNames[j.Name] and (j:IsA("Motor6D") or j:IsA("AnimationConstraint")) and jointFrames(j) then rig[j.Name]=j end
	end
	for name in pairs(jointNames) do
		if not rig[name] then
			if not reported[char] then reported[char]=true;warn("[WeaponAim] Missing arm joint:",name) end
			return
		end
	end
	state.rig=rig
	print("[WeaponAim] Arm joints ready:",rig.RightShoulder.ClassName)
	return rig
end
-- Sample once after camera and body yaw. PreSimulation can run several
-- times before the next view update, especially in a background viewport.
local viewSample
RunService:BindToRenderStep("MercerAimSample",Enum.RenderPriority.Last.Value+30,function(dt)
	local cam=workspace.CurrentCamera
	local state=poseStates[player]
	local profile=Profiles[player:GetAttribute("SMHeldWeaponProfile")]
	if not cam or not profile or not (Weapon.IsAiming() or state and state.blend>.005) then
		viewSample=nil
		return
	end
	viewSample={camera=cam.CFrame,point=pointAt(cam,profile.Range),dt=dt,character=player.Character}
end)

Stack.apply(5,function(dt)
	for shooter,recoil in pairs(impulses) do
		local char=shooter.Character
		local h=char and char:FindFirstChildOfClass("Humanoid")
		if char~=recoil.character or not h or h.Health<=0 or h:GetAttribute("SMRagdolled") or shooter:GetAttribute("SMHeldId")~=recoil.id then
			impulses[shooter]=nil
		else
			recoil.amount*=math.exp(-dt*recoil.decay)
			if recoil.amount<.05 then impulses[shooter]=nil end
		end
	end
	for _,shooter in ipairs(Players:GetPlayers()) do
		local char=shooter.Character
		local h=char and char:FindFirstChildOfClass("Humanoid")
		local root=char and char:FindFirstChild("HumanoidRootPart")
		local localPlayer=shooter==player
		local aiming=not shooter:GetAttribute("SMReloadEnd") and (localPlayer and Weapon.IsAiming() and Input.CanLook() or not localPlayer and shooter:GetAttribute("SMWeaponState")=="Aiming")
		local state=poseStates[shooter]
		if not char or not root or not h or h.Health<=0 or h:GetAttribute("SMRagdolled") or not Profiles[shooter:GetAttribute("SMHeldWeaponProfile")] or (not localPlayer and workspace.CurrentCamera and (workspace.CurrentCamera.CFrame.Position-root.Position).Magnitude>180) then
			poseStates[shooter]=nil
			continue
		end
		if not state or state.character~=char then
			state={character=char,angle=0,blend=0,joints=Sampler.rig(char)}
			poseStates[shooter]=state
		end
		state.blend+=((aiming and 1 or 0)-state.blend)*(1-math.exp(-(aiming and 24 or 18)*dt))
		if not aiming and state.blend<.005 then state.parallax=nil;state.yaw=nil;state.tilt=nil;state.delta=nil;state.blend=0;continue end
		local rig=getRig(char,state)
		if not rig then continue end
		local right,left,elbow,wrist=rig.RightShoulder,rig.LeftShoulder,rig.RightElbow,rig.RightWrist
		local model=char:FindFirstChild("SMHeldItem")
		local tip=model and model:FindFirstChild("Muzzle",true)
		local palm=char:FindFirstChild("RightHand")
		if not tip or not palm then continue end
		if not state.joints[1] or not state.joints[1].Parent then state.joints=Sampler.rig(char) end
		local frames=G.frames(root.CFrame,state.joints,{})
		local torso,hand=frames[2],frames[9]
		if not torso or not hand then continue end
		local base=hand*palm.CFrame:ToObjectSpace(tip.WorldCFrame)
		local function shoulder(j)
			local _,c0=jointFrames(j)
			return torso*c0*j.Transform
		end
		local a,b=shoulder(right),shoulder(left)
		local pivot=(a.Position+b.Position)*.5
		local point
		if localPlayer then
			if not viewSample or viewSample.character~=char then continue end
			point=viewSample.point
		else
			point=pivot+(root.CFrame*CFrame.Angles(shooter:GetAttribute("SMAimPitch") or 0,0,0)).LookVector*100
		end
		local correction
		if localPlayer then
			state.kicking=impulses[shooter]~=nil
			correction=G.presentation(pivot,base,point,viewSample,root.CFrame,state)
		else
			correction=G.align(pivot,base,point)
		end
		local recoil=impulses[shooter]
		local kick=CFrame.fromAxisAngle(root.CFrame.RightVector,math.rad(recoil and recoil.amount or 0))
		local rotation=CFrame.new(pivot)*CFrame.identity:Lerp(kick*correction,state.blend)*CFrame.new(-pivot)
		local function set(j,cf)
			local offset=cf:ToObjectSpace(rotation*cf)
			j.Transform*=offset
			applied[j]=offset
		end
		set(right,a)
		-- Rotate the support arm toward the fore-end without moving the torso or muzzle.
		if shooter:GetAttribute("SMHeldKind")=="Rifle" and frames[6] then
			local body=model.PrimaryPart
			local center=body and body:GetAttribute("Center")
			if center then
				local weapon=hand*palm.CFrame:ToObjectSpace(body.CFrame)*CFrame.new(-center)
				local target=weapon:PointToWorldSpace(Vector3.new(-.035,.035,-.28))
				local reach=G.turn(frames[6].Position-b.Position,target-b.Position)
				local support=CFrame.new(b.Position)*CFrame.identity:Lerp(reach,state.blend)*CFrame.new(-b.Position)
				local offset=b:ToObjectSpace(rotation*support*b)
				left.Transform*=offset
				applied[left]=offset
				continue
			end
		end
		set(left,b)
	end
end)
-- Replicate only the cosmetic pitch, never use it to authorize damage.
local stanceRemote=RS:WaitForChild("SMWeaponStance")
local lastPose=0
RunService.Heartbeat:Connect(function()
	if not Weapon.IsAiming() or not Input.CanLook() or os.clock()-lastPose<.1 then return end
	local camera=workspace.CurrentCamera
	local id=player:GetAttribute("SMHeldId")
	if not camera or not id or id=="" then return end
	lastPose=os.clock()
	stanceRemote:FireServer(id,"AimPose",math.asin(math.clamp(camera.CFrame.LookVector.Y,-1,1)))
end)
Players.PlayerRemoving:Connect(function(shooter) impulses[shooter]=nil;poseStates[shooter]=nil end)
-- Cosmetic hit feedback is independent of movement, aim and damage authority.
local hitOverlay=Instance.new("Frame")
hitOverlay.Name="HitFeedback";hitOverlay.Size=UDim2.fromScale(1,1);hitOverlay.BackgroundColor3=Color3.fromRGB(105,24,24)
hitOverlay.BackgroundTransparency=1;hitOverlay.BorderSizePixel=0;hitOverlay.ZIndex=0;hitOverlay.Parent=gui
local hitTween
local flinches=setmetatable({},{__mode="k"})
local flinchOffsets={}
Stack.undo(6,function()
	for joint,offset in pairs(flinchOffsets) do
		if joint.Parent then joint.Transform=joint.Transform*offset:Inverse() end
	end
	table.clear(flinchOffsets)
end)
Stack.apply(6,function()
	for char,state in pairs(flinches) do
		local h=char:FindFirstChildOfClass("Humanoid")
		local age=os.clock()-state.start
		if not h or h.Health<=0 or h:GetAttribute("SMRagdolled") or age>=.24 or not char.Parent then
			flinches[char]=nil;continue
		end
		local envelope=math.sin(math.pi*math.clamp(age/.24,0,1))*(1-age/.24)
		for _,joint in ipairs(state.joints) do
			if joint.Parent and joint.Enabled then
				local offset=CFrame.Angles(math.rad(-state.strength*envelope),0,math.rad(state.side*state.strength*.4*envelope))
				joint.Transform=joint.Transform*offset
				flinchOffsets[joint]=offset
			end
		end
	end
end)
local function victimFeedback(victim,region,dealt,direction)
	if not victim or not victim:IsA("Model") or type(dealt)~="number" or dealt<=0 then return end
	if victim==player.Character then
		if hitTween then hitTween:Cancel() end
		hitOverlay.BackgroundTransparency=math.clamp(.86-dealt*.002,.72,.86)
		hitTween=TweenService:Create(hitOverlay,TweenInfo.new(.28,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{BackgroundTransparency=1})
		hitTween:Play()
	end
	local h=victim:FindFirstChildOfClass("Humanoid")
	if not h or h.Health<=0 or h:GetAttribute("SMRagdolled") then return end
	local root=victim:FindFirstChild("HumanoidRootPart")
	local side=root and root.CFrame.RightVector:Dot(direction) or 0
	if Players:GetPlayerFromCharacter(victim) and not h:GetAttribute("SMProne") and victim:FindFirstChild("UpperTorso") then return end
	local names=region=="Head" and {Neck=true} or {Waist=true}
	-- Avoid changing the firing-arm joint layer or lower-body locomotion.
	local joints={}
	for _,joint in ipairs(victim:GetDescendants()) do
		if names[joint.Name] and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then table.insert(joints,joint) end
	end
	flinches[victim]={start=os.clock(),strength=math.clamp(3+dealt*.08,3,9),side=side,joints=joints}
end
local function characterImpact(position,direction,distant)
	local holder=visualPart(Vector3.one*.05,Color3.new(1,1,1),CFrame.lookAt(position,position+direction),.45)
	holder.Transparency=1
	local e=Instance.new("ParticleEmitter")
	e.Texture="rbxasset://textures/particles/sparkles_main.dds"
	e.Rate=0;e.EmissionDirection=Enum.NormalId.Front;e.SpreadAngle=Vector2.new(30,30)
	e.Color=ColorSequence.new(Color3.fromRGB(120,30,30),Color3.fromRGB(70,18,18))
	e.Lifetime=NumberRange.new(.09,.18);e.Speed=NumberRange.new(2,5)
	e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.07),NumberSequenceKeypoint.new(1,0)})
	e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.28),NumberSequenceKeypoint.new(1,1)})
	e.LightEmission=0;e.Acceleration=Vector3.new(0,-7,0);e.Parent=holder;e:Emit(distant and 2 or 5)
end
local function render(shooter,id,key,origin,endpoint,hit,normal,material,victim,region,dealt,predicted)
	local profile=Profiles[key]
	if not profile then return end
	if shooter~=player then playRemoteGunshot(profile,origin) end
	local char=shooter.Character
	if (predicted or shooter~=player) and char and shooter:GetAttribute("SMHeldId")==id then
		local recoil=impulses[shooter]
		if not recoil or recoil.character~=char or recoil.id~=id then
			recoil={character=char,id=id,amount=0,decay=3/profile.AimRecovery}
			impulses[shooter]=recoil
		end
		recoil.amount=math.min(recoil.amount+profile.Recoil*3,16)
	end
	local delta=endpoint-origin
	if delta.Magnitude<.01 then return end
	local direction=delta.Unit
	if victim then victimFeedback(victim,region,dealt,direction) end
	local function impact(position,surfaceNormal,impactDistant)
		if victim and type(dealt)=="number" and dealt>0 then characterImpact(position,surfaceNormal,impactDistant)
		else particles(position,surfaceNormal,material,impactDistant) end
	end
	local size=profile.FlashScale
	local camera=workspace.CurrentCamera
	local distant=camera and (camera.CFrame.Position-origin).Magnitude>100
	-- Emit textured VFX from the center of the actual rendered muzzle.
	local model=char and char:FindFirstChild("SMHeldItem")
	local muzzle=model and model:FindFirstChild("Muzzle",true)
	local anchor
	if muzzle and muzzle:IsA("Attachment") and muzzle.Parent:IsA("BasePart")
		and shooter:GetAttribute("SMHeldId")==id and model:GetAttribute("WeaponProfile")==key then
		anchor=Instance.new("Attachment")
		anchor.CFrame=muzzle.CFrame
		anchor.Parent=muzzle.Parent
	else
		local holder=visualPart(Vector3.one*.05,Color3.new(1,1,1),CFrame.lookAt(origin,origin+direction),.8)
		holder.Transparency=1
		anchor=Instance.new("Attachment");anchor.Parent=holder
	end
	Debris:AddItem(anchor,.8)
	if predicted or shooter~=player then
	local eject=model and model:FindFirstChild("Eject",true)
	if not distant and eject and profile.ReloadStyle~="Cylinder" then
		local function casing()
			if not eject.Parent then return end
			local shell=Instance.new("Part")
			shell.Size=Vector3.new(.13,.055,.055)
			shell.Shape=Enum.PartType.Cylinder
			shell.Color=profile.ReloadStyle=="Tube" and Color3.fromRGB(160,56,36) or Color3.fromRGB(191,152,85)
			shell.Material=Enum.Material.Metal
			shell.CanCollide=false
			shell.CanTouch=false
			shell.CanQuery=false
			shell.CFrame=eject.WorldCFrame
			shell.Parent=workspace
			shell.AssemblyLinearVelocity=eject.WorldCFrame.RightVector*8+Vector3.yAxis*6
			shell.AssemblyAngularVelocity=Vector3.new(15,8,23)
			Debris:AddItem(shell,.36)
		end
		if profile.FireMode=="Pump" then task.delay(.38,casing) else casing() end
	end
	size=(.38*profile.FlashScale^.5)*fxRandom:NextNumber(.9,1.1)
	local function burst(texture,color,scale,life,speed,spread,count,locked,emission)
		local e=Instance.new("ParticleEmitter")
		e.Texture="rbxasset://textures/particles/"..texture
		e.Rate=0;e.EmissionDirection=Enum.NormalId.Front
		e.Color=color;e.Lifetime=life;e.Speed=speed
		e.SpreadAngle=Vector2.new(spread,spread)
		e.Size=scale;e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.45,.12),NumberSequenceKeypoint.new(1,1)})
		e.Rotation=NumberRange.new(-180,180)
		e.LightEmission=emission;e.LightInfluence=1-emission
		e.LockedToPart=locked;e.Parent=anchor;e:Emit(count)
		return e
	end
	local function scale(a,b,c)
		return NumberSequence.new({NumberSequenceKeypoint.new(0,a*size),NumberSequenceKeypoint.new(.25,b*size),NumberSequenceKeypoint.new(1,c*size)})
	end
	burst("fire_main.dds",ColorSequence.new(Color3.fromRGB(255,249,205),Color3.fromRGB(255,132,25)),scale(.5,1.65,.15),NumberRange.new(.035,.05),NumberRange.new(2,4),6,2,true,1)
	if not distant then
		burst("fire_main.dds",ColorSequence.new(Color3.fromRGB(255,209,95),Color3.fromRGB(230,76,12)),scale(.55,1.3,.2),NumberRange.new(.04,.06),NumberRange.new(3,6),24,2,false,1)
		local sparks=burst("sparkles_main.dds",ColorSequence.new(Color3.fromRGB(255,232,150),Color3.fromRGB(255,105,20)),scale(.085,.06,0),NumberRange.new(.08,.17),NumberRange.new(9,18),22,5,false,1)
		sparks.Drag=5
		-- Thin exhaust-like wisps, not a dense expanding cloud.
		local heavy=key=="revolver_heavy"
		local smoke=burst("smoke_main.dds",ColorSequence.new(Color3.fromRGB(155,153,148),Color3.fromRGB(115,115,115)),
			NumberSequence.new({NumberSequenceKeypoint.new(0,.11),NumberSequenceKeypoint.new(.4,heavy and .30 or .24),NumberSequenceKeypoint.new(1,heavy and .42 or .34)}),
			heavy and NumberRange.new(.55,.8) or NumberRange.new(.42,.62),
			NumberRange.new(1.5,2.5),5,heavy and 5 or 4,false,0)
		smoke.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.65),NumberSequenceKeypoint.new(.12,.38),NumberSequenceKeypoint.new(.5,.62),NumberSequenceKeypoint.new(1,1)})
		smoke.Acceleration=Vector3.new(0,2.8,0)
		smoke.Drag=1.5
		smoke.RotSpeed=NumberRange.new(-18,18)
		smoke.Orientation=Enum.ParticleOrientation.VelocityParallel
		smoke.Squash=NumberSequence.new({NumberSequenceKeypoint.new(0,-.65),NumberSequenceKeypoint.new(.5,-.5),NumberSequenceKeypoint.new(1,-.25)})
		local light=Instance.new("PointLight");light.Color=Color3.fromRGB(255,187,94)
		light.Range=key=="revolver_heavy" and 7 or 6;light.Brightness=key=="revolver_heavy" and 2.5 or 2;light.Parent=anchor
		TweenService:Create(light,TweenInfo.new(.055),{Brightness=0}):Play()
	end
	end
	if predicted then return end
	-- Render a traveling cosmetic projectile along the confirmed server ray.
	-- Damage and collision remain entirely server-authoritative.
	local visualOrigin=anchor.WorldPosition
	local travel=endpoint-visualOrigin
	if travel.Magnitude<.05 then
		if hit then impact(endpoint,(normal and normal.Magnitude>.1) and normal or -direction,false) end
		return
	end
	-- A single continuous beam grows with the visual projectile, then fades.
	-- No frame-sampled Trail segments or separate muzzle streak.
	local heading=travel.Unit
	local duration=math.clamp(travel.Magnitude/650,.035,.46)
	local fadeTime=.18
	local holder=visualPart(Vector3.one*.01,Color3.new(1,1,1),CFrame.new(visualOrigin),duration+fadeTime+.2)
	holder.Transparency=1
	local startPoint=Instance.new("Attachment");startPoint.Parent=holder
	local endPoint=Instance.new("Attachment");endPoint.Position=heading*.01;endPoint.Parent=holder
	local beam=Instance.new("Beam")
	beam.Attachment0=startPoint;beam.Attachment1=endPoint
	beam.FaceCamera=true;beam.Segments=16
	beam.Width0=.035;beam.Width1=.055
	beam.Color=ColorSequence.new(Color3.fromRGB(186,184,174),Color3.fromRGB(224,221,209))
	beam.LightEmission=.15;beam.LightInfluence=.35
	beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.7),NumberSequenceKeypoint.new(1,.4)})
	-- Each point fades according to when the projectile passed it.
	local function updateFade(elapsed,progress)
		local points={}
		for i=0,8 do
			local u=i/8
			local passedAt=duration*progress*u
			local age=math.max(0,elapsed-passedAt)
			local fade=math.clamp(age/fadeTime,0,1)
			local base=.7-.3*u
			points[i+1]=NumberSequenceKeypoint.new(u,base+(1-base)*fade)
		end
		beam.Transparency=NumberSequence.new(points)
	end
	beam.Parent=holder
	local elapsed=0
	local arrived=false
	local connection
	connection=RunService.RenderStepped:Connect(function(dt)
		if not holder.Parent then connection:Disconnect();return end
		elapsed+=dt
		local progress=math.min(elapsed/duration,1)
		endPoint.Position=travel*progress
		updateFade(elapsed,progress)
		if progress>=1 and not arrived then
			arrived=true
			if hit then
				local surfaceNormal=(normal and normal.Magnitude>.1) and normal or -direction
				local impactDistant=camera and (camera.CFrame.Position-endpoint).Magnitude>100
				impact(endpoint+surfaceNormal*.025,surfaceNormal,impactDistant)
			end
		end
		if arrived then
			if elapsed>=duration+fadeTime then connection:Disconnect();holder:Destroy() end
		end
	end)
end
localFlash=function(shooter,id,key,profile,point)
	local model=shooter.Character:FindFirstChild("SMHeldItem")
	local tip=model and model:FindFirstChild("Muzzle",true)
	if tip then render(shooter,id,key,tip.WorldPosition,point,false,nil,nil,nil,nil,0,true) end
end
remote.OnClientEvent:Connect(function(shooter,id,key,origin,endpoint,hit,normal,material,victim,region,dealt)
	if shooter~=player and victim~=player.Character and workspace.CurrentCamera and
		(workspace.CurrentCamera.CFrame.Position-origin).Magnitude>260 and (workspace.CurrentCamera.CFrame.Position-endpoint).Magnitude>125 then return end
	render(shooter,id,key,origin,endpoint,hit,normal,material,victim,region,dealt,false)
end)
