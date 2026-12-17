-- Layer over the existing gait, before tracking and recoil. No independent tracks.
local cfg=require(game.ReplicatedStorage.MeleeConfig)
local Pose={}
local events=setmetatable({},{__mode="k"})
local function record(c)
	local e=events[c] or {}
	events[c]=e
	return e
end
function Pose.swing(c,index,start)
	local e=record(c)
	e.index,e.start=index,start
end
function Pose.cancel(c)
	if c then record(c).start=nil end
end
function Pose.hit(c,dir,block)
	local e=record(c)
	e.hit,e.dir,e.block=os.clock(),dir,block
end
local function smooth(x)
	x=math.clamp(x,0,1)
	return x*x*(3-2*x)
end
local function angles(x,y,z)
	return CFrame.Angles(math.rad(x),math.rad(y),math.rad(z))
end
function Pose.apply(s,dt,allowed)
	local c,h=s.char,s.h
	local e=events[c]
	local now=workspace:GetServerTimeNow()
	local age=e and e.start and now-e.start or 99
	local i=e and e.index or 1
	local strike=cfg.Chain[i]
	local guarding=h:GetAttribute("SMGuard")
	if s.localView then guarding=h:GetAttribute("SMLocalGuard") end
	local ready=allowed and (guarding or age<strike.Recovery+cfg.Ready)
	if s.localView and not h:GetAttribute("SMFightSpeed") and not guarding and age>.08 then ready=false end
	local w=math.clamp((s.fight or 0)+(ready and 7 or -6)*dt,0,1)
	s.fight=w
	s.cover=math.clamp((s.cover or 0)+(guarding and 10 or -12)*dt,0,1)
	local hit=e and e.hit and os.clock()-e.hit or 99
	if w==0 and hit>.37 then return end
	local function base(j) return s.out[j] or s.joints[j].Transform end
	local function mix(j,v,weight)
		if s.joints[j] then s.out[j]=base(j):Lerp(v,weight) end
	end
	if w>0 then
		local cover=smooth(s.cover)
		local weight=smooth(w)
		local t=age/strike.Contact
		local wind=smooth(t/.36)*(1-smooth((t-.36)/.44))
		local reach=smooth((t-.26)/.74)*(1-smooth((age-strike.Contact-.025)/(strike.Recovery-strike.Contact-.035)))
		local swing=reach-.22*wind
		local hand=i==2 and 1 or -1
		local hook=i==3
		local twist= -12+hand*(hook and 30 or 23)*swing
		local breath=math.sin(now*3.6)*1.8
		local torso=angles(-6-cover*4-5*reach+breath*.45,twist,hand*reach*3)
		mix(2,torso,weight)
		mix(3,angles(4+cover*2,-twist*.88,0),weight)
		for side=-1,1,2 do
			-- Set a split stance at rest, returning sole ownership to gait on travel.
			local hip=side<0 and 10 or 13
			local plant=weight*(1-smooth(s.g and s.g.move or 0))
			if plant>0 then
				local bend=14+cover*4
				local step=-side*10
				mix(hip,angles(bend*.5+step,-side*7,side*6),plant)
				mix(hip+1,angles(-bend,0,0),plant)
				mix(hip+2,angles(bend*.5-step,0,-side*6),plant)
			end
			local j=side<0 and 4 or 7
			local lead=side<0 and 1 or 0
			local power=side==hand and reach or 0
			local lift=30+lead*13+cover*(23-8*lead)+breath
			local chamber=angles(0,side*(22+cover*13)-twist*.5,0)*angles(lift-(side==hand and wind*12 or 0),0,side*4)
			local extension=angles(0,side*(hook and 35 or 20)-twist*.75,0)*angles(hook and 85 or 101,0,side*(hook and 27 or 4))
			mix(j,chamber:Lerp(extension,power),weight)
			mix(j+1,angles(99-lead*9+cover*5,0,-side*10):Lerp(angles(hook and 41 or 6,0,0),power),weight)
			mix(j+2,angles(-5,0,side*4),weight)
		end
	end
	if hit<.37 then
		local pulse=smooth(hit/.065)*(1-smooth((hit-.065)/.305))
		local d=e.dir
		local k=e.block and .35 or 1
		if s.joints[2] then s.out[2]=base(2)*angles(-14*d.Z,14*d.X,12*d.X):Lerp(CFrame.identity,1-pulse*k) end
		if s.joints[3] then s.out[3]=base(3)*angles(-6*d.Z,9*d.X,4*d.X):Lerp(CFrame.identity,1-pulse*k) end
	end
end
return Pose
