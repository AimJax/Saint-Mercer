-- Small two-bone correction during support. No root movement, collision or
-- physics changes. Solve in the current rig, using either joint representation.
local Support={}
local function ends(j)
	if not j then return end
	if j:IsA("Motor6D") then return j.C0,j.C1 end
	local a,b=j.Attachment0,j.Attachment1
	if a and b then return a.CFrame,b.CFrame end
end

local function align(from,to)
	local axis=from:Cross(to)
	if axis.Magnitude<1e-6 then return CFrame.identity end
	return CFrame.fromAxisAngle(axis.Unit,math.atan2(axis.Magnitude,from:Dot(to)))
end

local function write(s,i,cf)
	local joint=s.joints[i]
	s.base[i]=s.base[i] or joint.Transform
	joint.Transform=cf
	-- Interruptions start at the solved pose, including the last support correction.
	s.last[i]=cf
end

local function solve(s,i,pelvis,dt,floor,maxAge)
	local joints=s.joints
	local a,b=ends(joints[i])
	local c,d=ends(joints[i+1])
	local e,f=ends(joints[i+2])
	if not (a and c and e) then return end
	local origin=pelvis*a
	local hip=origin*joints[i].Transform
	local knee=hip*b:Inverse()*c*joints[i+1].Transform
	local ankle=knee*d:Inverse()*e*joints[i+2].Transform
	local foot=ankle*f:Inverse()
	local state=s.feet[i]
	local sole=foot.Position.Y-floor-s.sole
	local weight=1- math.clamp((sole-.025)/.125,0,1)
	if weight<.01 or foot.UpVector.Y<.91 then
		state.anchor=nil
	elseif not state.anchor then
		state.anchor=foot.Position
		state.age=0
	end
	local goal=Vector3.zero
	if state.anchor then
		state.age+=dt
		local offset=(state.anchor-foot.Position)*Vector3.new(1,0,1)
		if offset.Magnitude>.42 then offset=offset.Unit*.42 end
		local release=math.clamp((maxAge-state.age)/.065,0,1)
		goal=offset*(weight*release)
	end
	-- Fast acquisition, soft release into swing. Never pull a planted foot
	-- back to a stale contact after the body has turned or teleported.
	local error=goal-state.bias
	local limit=dt*5.5
	state.bias+=error.Magnitude>limit and error.Unit*limit or error
	if state.bias.Magnitude<.001 then return end

	local thigh=knee.Position-hip.Position
	local shin=ankle.Position-knee.Position
	local target=ankle.Position+state.bias-hip.Position
	local l,m=thigh.Magnitude,shin.Magnitude
	local dist=target.Magnitude
	if dist<math.abs(l-m)+.05 or dist>=l+m-.003 then return end
	local down=target.Unit
	local pole=thigh-down*thigh:Dot(down)
	if pole.Magnitude<.035 then return end
	local projection=(l*l-m*m+dist*dist)/(2*dist)
	local newThigh=down*projection+pole.Unit*math.sqrt(math.max(0,l*l-projection*projection))
	local newHip=align(thigh,newThigh)*hip.Rotation
	local newKnee=align(shin,target-newThigh)*knee.Rotation
	local strength=math.min(math.clamp((l+m-dist-.003)/.085,0,1),math.clamp((pole.Magnitude-.035)/.12,0,1),s.support)
	local function corrected(prev,world,old)
		return old:Lerp(CFrame.new(old.Position)*prev.Rotation:Inverse()*world,strength)
	end
	write(s,i,corrected(origin,newHip,joints[i].Transform))
	write(s,i+1,corrected(newHip*b:Inverse()*c,newKnee,joints[i+1].Transform))
	write(s,i+2,corrected(newKnee*d:Inverse()*e,ankle.Rotation,joints[i+2].Transform))
end

function Support.apply(s,dt,active)
	local g=s.g
	-- Leave the approved walk and sprint untouched. Use support correction
	-- for intermediate gait weights, moving stance changes and aim travel.
	-- The incoming jog swings close to the floor before touchdown. Do
	-- not acquire a walk anchor there and drag it past the leg's reach.
	local fromWalk=g.weight>(s.priorJog or 0) and not g.fast
	s.priorJog=g.weight
	local mixed=g.weight>0 and g.weight<1 and not fromWalk
	local needed=g.moving and (g.aim>0 or g.low>0 or mixed or s.direction)
	s.support=math.clamp((s.support or 0)+(needed and dt or -dt)/.085,0,1)
	if not active or s.stance=="Prone" or s.support==0 then
		s.feet=nil
		s.support=0
		return
	end
	if not s.feet then
		s.feet={[10]={bias=Vector3.zero},[13]={bias=Vector3.zero}}
		local foot=s.char:FindFirstChild("RightFoot")
		s.sole=foot and foot.Size.Y*.5 or .15
	end
	local a,b=ends(s.joints[1])
	if not a then return end
	local pelvis=s.root.CFrame*a*s.joints[1].Transform*b:Inverse()
	local floor=s.root.Position.Y-s.root.Size.Y*.5-s.h.HipHeight
	local age=math.clamp(.4/math.max(.1,g.rate),.14,.38)
	solve(s,10,pelvis,dt,floor,age)
	solve(s,13,pelvis,dt,floor,age)
end
return Support
