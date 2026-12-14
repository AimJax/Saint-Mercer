-- Run in Studio Client. Fixed deltas exercise the clock independently of rendering.
local Blend=require(game.Players.LocalPlayer.PlayerScripts.GaitBlend)
local results={}
for _,fps in {30,60,120} do
 local avatar={}
 local s=Blend.state(avatar)
 local dt=1/fps
 local function run(speed,side,low,seconds)
  for i=1,math.round(fps*seconds) do
   local prev=s.lean
   Blend.tick(s,dt,speed,low,false,side,false,0)
   assert(s.phase>=0 and s.phase<1 and math.abs(s.lean-prev)<=dt/.165+.00001)
   assert(s.weight>=0 and s.weight<=1 and s.crouch>=0 and s.crouch<=1)
  end
 end
 run(14,1,false,.5)
 assert(s.weight==1 and s.amount==1)
 local phase=s.phase
 run(14,-1,false,1)
 assert(math.abs((s.phase-phase)%1-(1/.72)%1)<1e-5)
 assert(s.amount==-1)
 run(22,0,false,.5)
 assert(s.weight==0 and s.fast)
 run(6,0,true,.5)
 assert(s.crouch==1 and not s.fast)
 run(7,0,false,.5)
 local track={Length=1,TimePosition=0,IsPlaying=true}
 Blend.started(avatar,"Walk",track)
 Blend.started(avatar,"Idle",{})
 run(0,0,false,.1)
 local last=s.phase
 Blend.started(avatar,"Walk",track)
 assert(math.abs(track.TimePosition-(last+.21)%1)<1e-6)
 run(0,0,false,.5)
 assert(not s.moving)
 Blend.clear(s)
 assert(s.track==nil and s.weight==0 and s.amount==0)
 table.insert(results,fps)
end
return results
