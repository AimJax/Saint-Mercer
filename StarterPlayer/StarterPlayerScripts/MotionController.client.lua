local studio=game:GetService("RunService"):IsStudio()
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Stack=require(script.Parent:WaitForChild("MotionStack"))
local Weapon=require(script.Parent:WaitForChild("WeaponState"))
local Steps=require(script.Parent:WaitForChild("FootstepController"))
local Input=require(script.Parent:WaitForChild("InputController"))
local Rules=require(RS:WaitForChild("MotionRules"))
local Sampler=require(RS:WaitForChild("MotionSampler"))
local packed=require(RS:WaitForChild("MotionData"))
local contacts=require(RS:WaitForChild("MotionContacts"))
local speeds={}
for _,row in require(RS:WaitForChild("MotionIndex")) do
	if row[4]=="packed hook" then speeds[row[2]]=row[8] end
end

local me=Players.LocalPlayer
local states,cache={},{}
local function clip(name)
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
	s={char=char,h=h,root=root,joints=Sampler.rig(char),base={},fade={},last={},out={},phase=0,
		stance="Stand",lean="",forward=root.CFrame.LookVector,player=player,localView=player==me}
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
		if a.nextName then once(s,layer,a.nextName) end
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
	local owns=contacts[k]~=nil or s.stance=="Prone"
	if s.h:GetAttribute("SMPackedSteps")~=owns then s.h:SetAttribute("SMPackedSteps",owns) end
	if contacts[k] and k==s.previous and Input.CanLook() then
		for _,marker in contacts[k] do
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
	local kind=p:GetAttribute("SMHeldKind")
	if kind=="Rifle" then return kind end
	if kind=="Pistol" then return p:GetAttribute("SMHeldWeaponProfile")=="revolver_heavy" and "Revolver" or kind end
end

RS:WaitForChild("SMItemMotion").OnClientEvent:Connect(function(char,name)
	local p=Players:GetPlayerFromCharacter(char)
	local s=p and get(p)
	if s then once(s,"item",name) end
end)
RS:WaitForChild("SMWeaponFire").OnClientEvent:Connect(function(p,id,profile,origin,point,_,_,_,victim,region,dealt,_,part)
	local s=get(p)
	if s and p:GetAttribute("SMHeldId")==id then
		local kind=profile=="revolver_heavy" and "Revolver" or "Pistol"
		local prefix=s.stance=="Prone" and "Prone" or s.lean
		local suffix=prefix=="" and s.stance=="Crouch" and "Crouch" or ""
		once(s,"shot",prefix..kind.."Shoot"..suffix)
	end
	local owner=victim and Players:GetPlayerFromCharacter(victim)
	local target=owner and get(owner)
	if target and dealt and dealt>0 and target.stance~="Prone" then
		local left=part and part:find("Left")~=nil or not part and target.root.CFrame:PointToObjectSpace(point).X<0
		once(target,"hit",Rules.hit(region,left))
	end
end)

local function ground(s,dt,speed,dir,clock)
	local h,p=s.h,s.player
	local prone=h:GetAttribute("SMProne")
	local crouch=h:GetAttribute("SMCrouched")
	local stance=prone and "Prone" or crouch and "Crouch" or "Stand"
	local lean=Rules.lean(crouch,h:GetAttribute("SMLean") or 0)
	local kind=weapon(p)
	local busy=p:GetAttribute("SMWeaponTransition")
	local aim=kind and ((s.localView and Weapon.IsAiming()) or (not s.localView and p:GetAttribute("SMWeaponState")=="Aiming"))
	local moving=speed>(prone and .07 or .35)
	local target=s.localView and (h:GetAttribute("SMTargetSpeed") or 0) or speed
	local gait=moving and not crouch and not aim and (target>18 and "Sprint" or target>10.5 and "Jog" or "Walk") or nil
	if stance~=s.stance then
		s.turn=nil
		once(s,"change",Rules.change(s.stance,stance))
		s.leanChange,s.shot,s.item,s.aimChange=nil,nil,nil,nil
	elseif gait~=s.gait and gait and s.gait and not s.change then
		once(s,"change",s.gait.."To"..gait)
	end
	if not moving and s.change and s.change.name:find("To") and not s.change.name:find("Prone") then s.change=nil end
	if lean~=s.lean and stance==s.stance then
		once(s,"leanChange",lean=="" and s.lean.."Exit" or s.lean=="" and lean.."Enter" or s.lean.."Switch")
		s.shot=nil
	end
	if kind~=s.kind or busy then s.shot,s.aimChange=nil,nil end
	if prone and kind and aim~=s.aim and s.kind==kind then
		once(s,"aimChange","Prone"..kind..(aim and "AimEnter" or "AimExit"))
	end
	if moving or lean~="" or busy then s.turn=nil end
	local facing=s.root.CFrame.LookVector
	if not moving and not s.change and not s.turn and lean=="" and (not crouch or prone) then
		local angle=math.deg(math.atan2(s.forward:Cross(facing).Y,s.forward:Dot(facing)))
		local mag=math.abs(angle)
		if mag>(prone and 22 or 35) then
			local side=angle>0 and "Left" or "Right"
			once(s,"turn",prone and "ProneTurn"..side or "Turn"..side..(mag>135 and "180" or mag>65 and "90" or "45"))
			s.forward=facing
		end
	else s.forward=facing end
	s.stance,s.lean,s.gait,s.aim,s.kind=stance,lean,gait,aim,kind
	local k=Rules.travel(stance,aim,dir.X,dir.Z,speed)
	local c=clip(k)
	local t=0
	if c then
		local rate=speeds[k]>0 and math.clamp(speed/speeds[k],.05,1.8) or 1
		s.phase=(s.phase+dt*rate/c.length)%1
		t=s.phase*c.length
		Sampler.sample(c,t,s.out,nil,kind and not prone or busy)
		if prone and moving then
			-- Both cycles use the same normalized time. Keep the dominant direction at ties.
			local lateral=math.abs(dir.X)>math.abs(dir.Z)
			local other=lateral and (dir.Z>0 and "CrawlBackward" or "CrawlForward") or (dir.X<0 and "CrawlLeft" or "CrawlRight")
			local sum=math.abs(dir.X)+math.abs(dir.Z)
			local weight=math.min(math.abs(dir.X),math.abs(dir.Z))/math.max(sum,.001)
			if weight>.02 then
				local blend=clip(other)
				Sampler.sample(blend,s.phase*blend.length,s.out,weight)
			end
		end
	end
	if moving and s.change and (s.change.name:find("^Land") or s.change.name:find("^Recover")) then s.change=nil end
	local transient,at=playOnce(s,"change",dt,kind and not prone or busy)
	if not transient then transient,at=playOnce(s,"turn",dt,kind and not prone) end
	steps(s,transient or k,at or t)
	if lean~="" then loop(s,lean..(moving and "Move" or ""),clock) end
	playOnce(s,"leanChange",dt)
	if kind and not busy then
		local prefix=prone and "Prone" or aim and lean or ""
		local pose=aim and "Aim" or not crouch and p:GetAttribute("SMWeaponState")=="Sprint" and "Sprint" or "LowReady"
		local normal=kind..pose..(crouch and not prone and "Crouch" or "")
		local special=prefix..kind..pose
		loop(s,prefix~="" and packed[special] and special or normal,clock)
		playOnce(s,"aimChange",dt)
		playOnce(s,"shot",dt)
	end
	if busy or prone then s.item=nil else playOnce(s,"item",dt) end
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
		states[s.player]=nil
		steps(s,nil,0)
		return
	end
	local onGround=(state==HS.Running or state==HS.Landed) and h.FloorMaterial~=Enum.Material.Air
	if not onGround then
		steps(s,nil,0)
		s.change,s.turn,s.leanChange,s.shot,s.hit,s.item,s.aimChange=nil,nil,nil,nil,nil,nil,nil
		if state==HS.Seated then
			s.seated=true
			if s.state~=state then once(s,"sit","SitDown") end
			loop(s,"SeatedIdle",now)
			playOnce(s,"sit",dt)
		elseif state==HS.Swimming then loop(s,"SwimBreaststroke",now)
		elseif state==HS.Jumping or state==HS.Freefall then
			s.peak=math.max(s.peak or r.Position.Y,r.Position.Y)
			if velocity.Y>0 and state==HS.Freefall then
				s.ascent=(s.ascent or 0)+dt
				Sampler.sample(clip("Ascent"),s.ascent,s.out)
			end
		end
	else
		if s.seated then once(s,"change","StandUp");s.seated=false;s.sit=nil end
		if s.peak and (s.state==HS.Freefall or s.state==HS.Jumping) then
			local drop=s.peak-r.Position.Y
			if drop>1.5 then
				local band=drop>=10 and "Hard" or drop>=5 and "Medium" or "Soft"
				once(s,"change","Land"..band,"Recover"..band)
			end
		end
		s.peak,s.ascent=nil,nil
		ground(s,dt,speed,speed>.01 and r.CFrame:VectorToObjectSpace(flat.Unit) or Vector3.zero,now)
	end
	s.state=state
	if studio and s.localView then
		local role=s.hit or s.shot or s.item or s.change or s.leanChange or s.aimChange or s.sit and state==HS.Seated and s.sit
		role=role and role.name or (state==HS.Swimming and "SwimBreaststroke" or state==HS.Seated and "SeatedIdle" or s.previous or s.lean)
		if h:GetAttribute("SMReviewRole")~=role then h:SetAttribute("SMReviewRole",role) end
	end
	local alpha=1-math.exp(-dt*27)
	for i,j in s.joints do
		local pose,old=s.out[i],s.last[i]
		if j.Parent and (pose or old) then
			local base=j.Transform
			s.base[i]=base
			local value=(old or base):Lerp(pose or base,alpha)
			if pose then s.fade[i]=nil else s.fade[i]=(s.fade[i] or 0)+dt end
			j.Transform=value
			if not pose and s.fade[i]>.14 then s.last[i]=nil else s.last[i]=value end
		end
	end
end

Stack.undo(1,function()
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
	debug.profileend()
end)
