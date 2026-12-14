-- One support clock per avatar. Phase 0 = right mid-support, .5 = left.
local Blend={}
local current=setmetatable({},{__mode="k"})
function Blend.state(h)
	local s=current[h]
	if not s then
		s={phase=0,rate=0,speed=0,weight=0,low=0,lean=0,move=0,aim=0,dir=0}
		current[h]=s
	end
	return s
end

function Blend.curve(a,b,x)
	local u=math.clamp((x-a)/(b-a),0,1)
	return u*u*(3-2*u)
end
local curve=Blend.curve

-- Bounded ramps retain their value through interruptions. Ease only the output.
local function approach(a,b,t)
	return a+math.clamp(b-a,-t,t)
end
local mid={Walk=.21,Sprint=.17,CrouchWalk=.26}
function Blend.started(h,name,track)
	local s=Blend.state(h)
	local offset=mid[name]
	if offset and track.Length>0 then
		if (s.recent or 0)>0 or s.travelling and (s.track or s.weight>.01 or s.crouch>.01 or s.aim>.01) then
			track.TimePosition=((s.phase+offset)%1)*track.Length
		else
			s.phase=(-offset)%1
		end
	end
	if not offset and s.track then s.recent=.21 end
	s.track=offset and track or nil
	s.offset=offset
end

function Blend.tick(s,dt,speed,crouch,prone,lean,aim,lateral)
	dt=math.min(dt,.1)
	s.recent=math.max(0,(s.recent or 0)-dt)
	s.speed+= (speed-s.speed)*(1-math.exp(-42*dt))
	local v=s.speed
	-- Separate stop and start thresholds reject contact noise against walls.
	s.moving=v>(s.moving and .62 or 1.7)
	s.fast=v>(s.fast and 13.15 or 14.85)
	s.travelling=v>.48
	s.low=approach(s.low,crouch and 1 or 0,dt/.22)
	s.move=approach(s.move,s.moving and 1 or 0,dt/.135)
	s.aim=approach(s.aim,aim and 1 or 0,dt/.14)
	s.lean=approach(s.lean,prone and 0 or lean,dt/.165)
	local low=approach(s.crouch or 0,curve(0,1,s.low)*(1-curve(7,15,v)),dt/.145)
	local jog=approach(s.weight,curve(7,13,v)*(1-curve(15,22,v)),dt/.125)
	local phase=s.phase
	local stride=7*1.00833333
	if s.fast then stride=22*.65 end
	stride+=(14*.72-stride)*jog
	stride+=(6*.698-stride)*low
	if aim and not prone then
		local strafe=crouch and 4*.7/.9 or 6*.7
		local aimStride=crouch and 6*.698 or 6*.68
		stride=aimStride+(strafe-aimStride)*curve(0,.6,lateral or 0)
	end
	local rate=speed/math.max(stride,.01)
	s.rate=rate
	local track=s.track
	if track and track.IsPlaying and track.Length>0 and not prone and low<.01 and jog<.01 and not aim then
		-- Follow the actual approved cycle, including its original start from rest.
		phase=(track.TimePosition/track.Length-s.offset)%1
	else
		phase=(phase+rate*dt)%1
	end
	s.phase=phase
	s.weight=jog
	s.crouch=low
	s.amount=math.sign(s.lean)*curve(0,1,math.abs(s.lean))
	return phase
end

function Blend.clear(s)
	s.phase,s.rate,s.speed,s.weight,s.low,s.lean,s.move,s.aim,s.amount,s.crouch=0,0,0,0,0,0,0,0,0,0
	s.moving,s.fast,s.travelling=false,false,false
	s.track=nil
	s.recent=0
end
return Blend
