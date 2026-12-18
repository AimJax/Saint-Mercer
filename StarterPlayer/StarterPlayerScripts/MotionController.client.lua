local studio=game:GetService("RunService"):IsStudio()
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Melee=require(script.Parent:WaitForChild("MeleePose"))
local Stack=require(script.Parent:WaitForChild("MotionStack"))
local Weapon=require(script.Parent:WaitForChild("WeaponState"))
local Steps=require(script.Parent:WaitForChild("FootstepController"))
local Input=require(script.Parent:WaitForChild("InputController"))
local Geometry=require(RS:WaitForChild("CombatGeometry"))
local Rules=require(RS:WaitForChild("MotionRules"))
local Sampler=require(RS:WaitForChild("MotionSampler"))
local packed=require(RS:WaitForChild("MotionData"))
local handling=require(RS:WaitForChild("HandlingProfiles"))
local flightData=require(RS:WaitForChild("FlightMotion"))
local rise=Sampler.decode(flightData.Rise)
local descent=Sampler.decode(flightData.Descent)
local contacts=require(RS:WaitForChild("MotionContacts"))
local Support=require(script.Parent:WaitForChild("FootSupport"))
local Blend=require(script.Parent:WaitForChild("GaitBlend"))
local Crawl=require(RS:WaitForChild("CrawlConfig"))
local jog=require(RS:WaitForChild("JogV2"))
local markers={{jog.left,"LeftFoot"},{jog.right,"RightFoot"}}
local me=Players.LocalPlayer
local states,cache={},{}
local function clip(name)
	if name=="JogV2" then cache.JogV2=cache.JogV2 or Sampler.decode(jog.data);return cache.JogV2 end
	if not name or not packed[name] then return end
	if not cache[name] then cache[name]=Sampler.decode(packed[name]) end
	return cache[name]
end

local function get(player)
	local char=player.Character
	if not char then return end
	local s=states[player]
	if s and s.char==char then return s end
	local h=char:FindFirstChildOfClass("Humanoid")
	local root=char:FindFirstChild("HumanoidRootPart")
	if not h or not root or h.Health<=0 or h:GetAttribute("SMRagdolled") or not char:FindFirstChild("UpperTorso") then return end
	s={char=char,h=h,root=root,joints=Sampler.rig(char),base={},pending={},last={},out={},tmp={},crawl=0,crawlWeight=0,g=Blend.state(h),
		stance="Stand",player=player,localView=player==me}
	states[player]=s
	return s
end
Players.PlayerRemoving:Connect(function(p) states[p]=nil end)

local function once(s,layer,name,nextName)
	if clip(name) then s[layer]={name=name,t=0,nextName=nextName} end
end
local function playOnce(s,layer,dt,keepArms)
	local a=s[layer]
	if not a then return end
	local c=clip(a.name)
	a.t+=dt
	if a.t>=c.length then
		s[layer]=nil
		if a.nextName then
			once(s,layer,a.nextName)
			return playOnce(s,layer,0,keepArms)
		end
		return
	end
	Sampler.sample(c,a.t,s.out,nil,keepArms)
	return a.name,a.t
end
local function loop(s,key,clock,keepArms)
	local c=clip(key)
	if c then Sampler.sample(c,clock%c.length,s.out,nil,keepArms) end
end
local function steps(s,k,t)
	if not s.localView then return end
	local events=k=="JogV2" and markers or contacts[k]
	local owns=events~=nil or s.stance=="Prone"
	if s.h:GetAttribute("SMPackedSteps")~=owns then s.h:SetAttribute("SMPackedSteps",owns) end
	if events and k==s.previous and Input.CanLook() then
		for _,marker in events do
			local time=marker[1]
			local passed=t>=s.previousT and s.previousT<time and t>=time
				or t<s.previousT and (time>s.previousT or time<=t)
			if passed and Stack.claimStep(os.clock()) then
				Steps.Play(s.char,marker[2],false)
			end
		end
	end
	s.previous,s.previousT=k,t
end
local function weapon(p)
	local family=handling[p:GetAttribute("SMHeldKind")]
	return family and family.Core
end

-- Optional action cues must never block the pose stack, even when a
-- server script loads late. Bind replacements without duplicating listeners.
local function listen(name,callback)
	local connection
	local function bind(remote)
		if remote.Name~=name or not remote:IsA("RemoteEvent") then return end
		if connection then connection:Disconnect() end
		connection=remote.OnClientEvent:Connect(callback)
	end
	RS.ChildAdded:Connect(bind)
	local existing=RS:FindFirstChild(name)
	if existing then bind(existing) end
end
listen("SMItemMotion",function(char,name)
	local p=Players:GetPlayerFromCharacter(char)
	local s=p and get(p)
	if s then once(s,"item",name) end
end)
local function reaction(p,id,profile)
	local s=get(p)
	if s and p:GetAttribute("SMHeldId")==id then
		local family=handling[p:GetAttribute("SMHeldKind")]
		local kind=family and family.Reaction
		if kind and s.stance=="Prone" then kind=family.ProneReactions[profile] or kind end
		local prefix=s.stance=="Prone" and "Prone" or ""
		local suffix=prefix=="" and s.stance=="Crouch" and "Crouch" or ""
		if kind then once(s,"shot",prefix..kind.."Shoot"..suffix) end
	end
end
Weapon.Shot.Event:Connect(reaction)
listen("SMWeaponFire",function(p,id,profile,origin,point,_,_,_,victim,region,dealt,_,part)
	if p~=me then reaction(p,id,profile) end
	local owner=victim and Players:GetPlayerFromCharacter(victim)
	local target=owner and get(owner)
	if target and dealt and dealt>0 and target.stance~="Prone" then
		local left=part and part:find("Left")~=nil or not part and target.root.CFrame:PointToObjectSpace(point).X<0
		once(target,"hit",Rules.hit(region,left))
	end
end)

-- Sample masked channels onto the current composed pose. Animator remains
-- the source for any untouched channel, including approved walking.
local function mix(s,name,phase,w,keepArms)
	if w<=.0001 then return end
	local c=clip(name)
	if not c then return end
	local tmp=s.tmp
	table.clear(tmp)
	Sampler.sample(c,(phase%1)*c.length,tmp,nil,keepArms)
	for i,v in tmp do
		if s.joints[i] then
			local base=s.out[i] or s.joints[i].Transform
			s.out[i]=base:Lerp(v,math.min(1,w))
		end
	end
end

local function ground(s,dt,speed,dir,clock)
	local h,p,g=s.h,s.player,s.g
	local prone=h:GetAttribute("SMProne")==true
	local crouch=h:GetAttribute("SMCrouched")==true
	local stance=prone and "Prone" or crouch and "Crouch" or "Stand"

	local kind=weapon(p)
	local busy=p:GetAttribute("SMWeaponTransition")
	local aim=kind~=nil and not busy and not p:GetAttribute("SMReloadEnd") and ((s.localView and Weapon.IsAiming()) or (not s.localView and p:GetAttribute("SMWeaponState")=="Aiming"))
	local phase=Blend.tick(g,dt,speed,crouch,prone,aim,math.abs(dir.X))
	local moving=if prone then speed>.07 else g.moving
	if moving and not prone and math.abs(dir.Z)>.35 and (aim or crouch) then
		local back=dir.Z>.35
		if s.backward~=nil and s.backward~=back then s.bridge=.115 end
		s.backward=back
	end
	if stance~=s.stance then
		s.shot,s.item,s.aimChange,s.change=nil,nil,nil,nil
		if prone or s.stance=="Prone" then
			s.bridge=.25
			s.posture=true
			-- Static plant studies cannot track travel or restart midway.
			if not moving and clock-(s.lastPosture or 0)>1.3 then
				once(s,"change",Rules.change(s.stance,stance))
			end
		end
		s.lastPosture=clock
	end
	local heldId=p:GetAttribute("SMHeldId")
	if heldId~=s.heldId or kind~=s.kind or busy then s.shot,s.aimChange=nil,nil end
	s.heldId=heldId
	if prone and kind and aim~=s.aim and s.kind==kind then
		once(s,"aimChange","Prone"..kind..(aim and "AimEnter" or "AimExit"))
	end
	if moving and s.change and not (s.change.name:sub(1,4)=="Land" and s.change.t<.14 and speed<1.7) then
		s.bridge=prone and .2 or .12
		s.posture=prone or s.change.name:find("Prone")~=nil
		s.change=nil
	end
	if crouch and not aim and dir.Z==0 and moving then s.backward=false end
	s.stance,s.aim,s.kind=stance,aim,kind
	local arms=kind~=nil or busy~=nil
	local dominant,time
	local move=Blend.curve(0,1,g.move)
	if prone then
		local sum=math.abs(dir.X)+math.abs(dir.Z)
		local lateral=math.abs(dir.X)/math.max(.01,sum)
		local a=dir.Z>0 and "CrawlBackward" or "CrawlForward"
		local b=dir.X<0 and "CrawlLeft" or "CrawlRight"
		local stride=Crawl.Speed*Crawl.Period
		s.crawl=(s.crawl+dt*speed/stride)%1
		s.crawlWeight=math.clamp(s.crawlWeight+(moving and dt or -dt)/.19,0,1)
		if moving then
			if (s.forward and s.forward~=a and lateral<.9) or (s.lateral and s.lateral~=b and lateral>.1) then s.bridge=.18 end
			s.forward,s.lateral=a,b
			s.ratio=s.ratio and s.ratio+math.clamp(lateral-s.ratio,-dt*6,dt*6) or lateral
		end
		loop(s,"ProneIdle",clock)
		if s.forward then
			local w=Blend.curve(0,1,s.crawlWeight)
			mix(s,s.forward,s.crawl,w)
			mix(s,s.lateral,s.crawl,w*s.ratio)
			if w>.5 then dominant=s.ratio>.5 and s.lateral or s.forward end
		end
		dominant=dominant or "ProneIdle"
	else
		s.crawlWeight=0
		-- Weighted speed bands overlap. Crouch follows physical braking.
		local jog=g.weight*move
		local low=g.crouch*move
		local lateral=math.abs(dir.X)
		s.strafe=math.clamp((s.strafe or 0)+math.clamp(lateral-(s.strafe or 0),-dt*5,dt*5),0,1)
		local forward=not s.backward
		local aimWeight=Blend.curve(0,1,g.aim)
		local directional=move*(1-Blend.curve(7,11,g.speed))
		local role
		if moving and not aim and not crouch and (dir.Z>.35 or lateral>.38) then
			role=Rules.travel("Stand",false,dir.X,dir.Z,7)
		end
		if role~=s.direction then
			if role or s.direction then s.bridge=.095 end
			s.direction=role
		end
		if role then
			local t=(phase+.255)%1
			mix(s,role,t,directional,arms)
			if directional>.5 then dominant,time=role,t*clip(role).length end
		end
		if jog>0 then
			mix(s,"JogV2",phase,jog,arms)
			if jog>=.5 then dominant,time="JogV2",phase*.72 end
		end
		local longitudinal=directional*aimWeight*(1-g.crouch)*(1-Blend.curve(.02,1,s.strafe))
		if longitudinal>0 then
			local k=forward and "AimForward" or "AimBackward"
			local t=(phase+.266)%1
			mix(s,k,t,longitudinal,true)
			if longitudinal>.5 then dominant,time=k,t*clip(k).length end
		end
		if low>0 then
			local k=s.backward and "CrouchBackward" or "CrouchWalk"
			local w=low*(1-aimWeight*Blend.curve(.02,1,s.strafe))
			local t=(phase+.255)%1
			mix(s,k,t,w,arms)
			if w>.5 then dominant,time=k,t*clip(k).length end
		end
	end
	local transient,at=playOnce(s,"change",dt,arms and not prone)
	steps(s,transient or dominant,at or time or 0)
	if kind and not busy then
		local normal=prone and "Prone"..kind or kind
		local suffix=crouch and not prone and "Crouch" or ""
		-- Resolve the sight line in root space. Preserve the pelvis and leg
		-- channels of the directional clips, including their contact timing.
		local lock=Blend.curve(0,1,g.aim)*Blend.curve(0,1,g.low)
		if lock>0 and not prone and kind==handling.Pistol.Core and s.joints[1] and s.joints[2] and s.joints[3] then
			local root=s.out[1] or s.joints[1].Transform
			local waist=s.out[2] or s.joints[2].Transform
			local neck=s.out[3] or s.joints[3].Transform
			-- The idle and strafe clips disagree on hip height. Bias toward
			-- their midpoint without lifting planted feet or freezing the gait.
			local level=Geometry.crouchWaist(root)
			s.out[2]=waist:Lerp(level,lock)
			s.out[3]=neck:Lerp(CFrame.Angles(math.rad(17),0,0),lock)
		end
		do
			local sprint=not crouch and p:GetAttribute("SMWeaponState")=="Sprint" and g.fast
			loop(s,normal..(sprint and "Sprint" or "LowReady")..suffix,clock)
			local aimed=normal.."Aim"..suffix
			if clip(aimed) then mix(s,aimed,clock/clip(aimed).length,Blend.curve(0,1,g.aim)) end
		end
		-- Cancel inherited gait yaw in root space before additive camera tracking.
		local steady=Blend.curve(0,1,g.aim)*(1-Blend.curve(0,1,g.low))
		if steady>.001 and not prone and s.joints[3] then
			local frames=Geometry.frames(CFrame.identity,s.joints,s.out)
			local head=frames[3]
			if head then
				local yaw=math.atan2(-head.LookVector.X,-head.LookVector.Z)
				local neck=s.joints[3]
				local mount=neck:IsA("Motor6D") and neck.C1 or neck.Attachment1.CFrame
				local basis=head.Rotation*mount.Rotation
				local correction=basis:Inverse()*CFrame.Angles(0,-.96*yaw*steady,0)*basis
				s.out[3]=(s.out[3] or neck.Transform)*correction
			end
		end
		playOnce(s,"aimChange",dt)
		playOnce(s,"shot",dt)
	end
	local finish=p:GetAttribute("SMReloadEnd")
	if finish and kind and not busy then
		local profile=require(RS.WeaponDefinitions)[p:GetAttribute("SMHeldWeaponProfile")]
		if profile then
			local family=profile.ReloadStyle=="Cylinder" and "Revolver" or profile.HoldType
			local c=clip((prone and "Prone" or "")..family.."Reload")
			if c then
				local progress=math.clamp(1-(finish-workspace:GetServerTimeNow())/profile.ReloadTime,0,1)
				Sampler.sample(c,c.length*progress,s.out)
			end
		end
		s.item=nil
	elseif busy or prone then s.item=nil else playOnce(s,"item",dt) end
	playOnce(s,"hit",dt)
end
local function update(s,dt)
	local h,r=s.h,s.root
	-- Appearance application can replace the entire joint set after spawn.
	if not s.joints[1] or not s.joints[1].Parent or not s.joints[4] or not s.joints[4].Parent then
		if os.clock()<(s.retry or 0) then return end
		s.retry=os.clock()+.25
		s.joints=Sampler.rig(s.char)
	end
	local state=h:GetState()
	local HS=Enum.HumanoidStateType
	local velocity=r.AssemblyLinearVelocity
	local flat=Vector3.new(velocity.X,0,velocity.Z)
	local speed=flat.Magnitude
	local now=os.clock()
	table.clear(s.out)
	if h.Health<=0 or h:GetAttribute("SMRagdolled") or state==HS.Ragdoll or state==HS.Physics
		or state==HS.FallingDown or state==HS.GettingUp or state==HS.PlatformStanding then
		table.clear(s.last)
		if studio and s.localView then h:SetAttribute("SMReviewRole","") end
		states[s.player]=nil
		steps(s,nil,0)
		return
	end
	local onGround=(state==HS.Running or state==HS.Landed) and h.FloorMaterial~=Enum.Material.Air
	-- A remote observer can see Air under a stationary avatar. The server
	-- clears prone on loss of support. Keep its pose while it remains valid.
	if not s.localView and h:GetAttribute("SMProne") and math.abs(velocity.Y)<1
		and (state==HS.Running or state==HS.Landed or state==HS.Freefall) then
		onGround=true
	end
	local airborne=not onGround and (state==HS.Jumping or state==HS.Freefall or state==HS.Running)
	s.airRole=nil
	if not airborne and not onGround then s.peak,s.airTime=nil,nil end
	if not onGround then
		Blend.clear(s.g)
		steps(s,nil,0)
		s.change,s.shot,s.hit,s.item,s.aimChange=nil,nil,nil,nil,nil
		if state==HS.Seated then
			s.seated=true
			if s.state~=state then once(s,"sit","SitDown") end
			loop(s,"SeatedIdle",now)
			playOnce(s,"sit",dt)
		elseif state==HS.Swimming then loop(s,"SwimBreaststroke",now)
		elseif airborne then
			s.peak=math.max(s.peak or r.Position.Y,r.Position.Y)
			-- Choose the entry once. Walking off a ledge skips the launch.
			if not s.airTime then
				s.airTime=(state==HS.Jumping or velocity.Y>4) and 0 or rise.length
			end
			s.airTime+=dt
			local kind=weapon(s.player)
			local rising=s.airTime<rise.length
			s.airRole=rising and "Rise" or "Descent"
			Sampler.sample(rising and rise or descent,rising and s.airTime or (s.airTime-rise.length)%descent.length,s.out,nil,kind~=nil)
			if kind and not s.player:GetAttribute("SMWeaponTransition") then loop(s,kind.."LowReady",now) end
		end
	else
		if s.seated then once(s,"change","StandUp");s.seated=false;s.sit=nil end
		if s.peak then
			local drop=s.peak-r.Position.Y
			if drop>1.5 then
				if drop<5 then
					once(s,"change","Touchdown")
				else
					local band=drop>=10 and "Hard" or "Medium"
					-- Land already contains the return to standing.
					once(s,"change","Land"..band)
				end
			end
		end
		s.peak,s.airTime=nil,nil
		ground(s,dt,speed,speed>.01 and r.CFrame:VectorToObjectSpace(flat.Unit) or Vector3.zero,now)
	end
	Melee.apply(s,dt,onGround and not s.kind and s.stance=="Stand")
	s.state=state
	if studio and s.localView then
		if h:GetAttribute("SMTrace") then local g=s.g;h:SetAttribute("SMBlendTrace",string.format("%.4f|%.3f|%.3f",g.phase,g.weight,g.crouch)) end
		local role=s.hit or s.shot or s.item or s.change or s.aimChange or s.sit and state==HS.Seated and s.sit
		role=role and role.name or (state==HS.Swimming and "SwimBreaststroke" or state==HS.Seated and "SeatedIdle" or s.airRole or s.previous or "")
		if h:GetAttribute("SMReviewRole")~=role then h:SetAttribute("SMReviewRole",role) end
	end
	-- Carry the residual from the last evaluated output across ownership
	-- changes. Never low-pass a planted foot along with a moving root.
	local action=s.hit or s.shot or s.item or s.aimChange or s.change or s.sit
	local mode=onGround and "ground" or (airborne and "flight" or state.Name)
	local upper=(s.kind or "")..(s.aim and "aim" or "")..(s.g.fast and "fast" or "")..s.stance
	local switch=s.mode~=mode
	local edge=action~=s.action
	for i,j in s.joints do
		if not j.Parent then continue end
		local base=j.Transform
		local target=s.out[i] or base
		local old=s.last[i]
		local arm=i>=4 and i<=9
		local airEdge=arm and ((switch and (mode=="flight" or s.mode=="flight")) or (edge and s.action and s.action.name=="Touchdown"))
		local duration=airEdge and (mode=="flight" and .085 or .15) or s.bridge or (switch and .10) or (edge and (s.shot and .025 or .125)) or (arm and s.upper~=upper and .12)
		if s.pending[i] and s.pending[i].posture and not s.posture and not switch then duration=nil end
		if duration and old then
			-- A cancelled prone action can uncover a track which is still
			-- fading up from zero. Follow its live target, not its initial delta.
			local posture=s.posture and onGround
			local reach
			local proneEntry=s.stance=="Prone" and not s.change
			if posture and (i==4 or i==7) then
				-- Going directly from backswing to overhead can take the
				-- shorter arc behind the back. Route both shoulders forward.
				local _,angle=old:ToObjectSpace(target):ToAxisAngle()
				if angle>math.rad(85) or (proneEntry and angle>math.rad(50)) then
					reach=CFrame.Angles(math.rad(64),0,math.rad(i==4 and -12 or 12))
				end
			end
			local impact=switch and s.mode=="flight" and onGround
			s.pending[i]={posture=posture,from=(posture or airEdge or impact) and old,via=reach,delta=target:ToObjectSpace(old),age=0,
				length=posture and (arm and .46 or .38) or duration}
		end
		local residual=s.pending[i]
		if residual then
			residual.age+=dt
			if residual.age>=residual.length then s.pending[i]=nil
			else
				local u=residual.age/residual.length
				if residual.from then
					local w=u*u*(3-2*u)
					if residual.via then
						local a=residual.from:Lerp(residual.via,w)
						local b=residual.via:Lerp(target,w)
						target=a:Lerp(b,w)
					else
						target=residual.from:Lerp(target,w)
					end
				else
					target*=residual.delta:Lerp(CFrame.identity,u*(2-u))
				end
			end
		end
		s.last[i]=target
		if s.out[i] or residual then
			s.base[i]=base
			j.Transform=target
		end
	end
	Support.apply(s,dt,onGround and not s.change and not s.hit)
	s.bridge,s.posture=nil,nil
	s.mode,s.upper,s.action=mode,upper,action
end
local boxers={}
if studio then
	local function attach(c)
		local h=c:WaitForChild("Humanoid",5)
		if not h or not c.Parent then return end
		boxers[c]={char=c,h=h,joints=Sampler.rig(c),out={},base={},phase=0}
	end
	game.CollectionService:GetInstanceAddedSignal("SMBoxer"):Connect(attach)
	game.CollectionService:GetInstanceRemovedSignal("SMBoxer"):Connect(function(c) boxers[c]=nil end)
	for _,c in game.CollectionService:GetTagged("SMBoxer") do attach(c) end
end
Stack.undo(1,function()
	for c,s in boxers do
		for i,v in s.base do if s.joints[i].Parent then s.joints[i].Transform=v end end
		table.clear(s.base)
	end
	for _,s in states do
		for i,base in s.base do
			local j=s.joints[i]
			if j.Parent then j.Transform=base end
		end
		table.clear(s.base)
	end
end)
Stack.apply(1,function(dt)
	debug.profilebegin("SM motion")
	local camera=workspace.CurrentCamera
	for _,p in Players:GetPlayers() do
		local r=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if not r or (p~=me and camera and (r.Position-camera.CFrame.Position).Magnitude>180) then states[p]=nil;continue end
		local s=get(p)
		if not s or not s.root.Parent then states[p]=nil;continue end
		update(s,dt)
	end
	for c,s in boxers do
		if s.h.Health<=0 then continue end
		-- Tags may replicate before a streamed avatar's constraints.
		if not s.complete then
			if os.clock()<(s.scan or 0) then continue end
			s.scan=os.clock()+.25
			s.joints=Sampler.rig(c)
			s.complete=true
			for i=1,15 do if not s.joints[i] then s.complete=false break end end
			if not s.complete then continue end
		end
		table.clear(s.out)
		if c.Name=="Footwork" and c.PrimaryPart then
			local vx=c.PrimaryPart.AssemblyLinearVelocity.X
			s.phase=(s.phase+dt*math.abs(vx)/5)%1
			local walk=clip(vx>0 and "StrafeLeft" or "StrafeRight")
			if walk then Sampler.sample(walk,s.phase*walk.length,s.out) end
		end
		Melee.apply(s,dt,true)
		for i,v in s.out do
			if not s.joints[i] or not s.joints[i].Parent then s.complete=false continue end
			s.base[i]=s.joints[i].Transform
			s.joints[i].Transform=v
		end
	end
	debug.profileend()
end)
