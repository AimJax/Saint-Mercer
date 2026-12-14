-- Run as Studio client on the project character.
local rs=game.ReplicatedStorage
local data=require(rs.MotionData)
local cfg=require(rs.CrawlConfig)
local index=require(rs.MotionIndex)
local sampler=require(rs.MotionSampler)
local names={}
local archived=0
for _,row in index do
 assert(not names[row[1]],row[1])
 names[row[1]]=true
 if row[2]:find("Lean") then
  assert(row[4]=="preview" and not data[row[2]])
  archived+=1
 end
 if row[1]:find("_CorrectionsV2") and row[2]:find("Crawl") then assert(row[8]==cfg.Speed) end
 assert(row[4]~="blocked")
end
assert(#index==253 and archived>0)
local checks=0
for _,role in {"CrawlForward","CrawlBackward","CrawlLeft","CrawlRight","JumpFlight","FistsFall","Touchdown"} do
 local clip=sampler.decode(data[role])
 local periodic=role:find("Crawl") or role=="FistsFall"
 if role:find("Crawl") then assert(math.abs(clip.length-cfg.Period)<1e-5) end
 local reference={}
 for _,hz in {30,60,120} do
  local distance=0
  local last
  for n=0,hz*2 do
   local now=distance/cfg.Speed
   local t=periodic and now%clip.length or math.min(clip.length,now)
   local pose={}
   sampler.sample(clip,t,pose)
   for i=1,15 do
    local cf=pose[i]
    assert(cf.Position.Magnitude<4 and cf.LookVector.Magnitude>.999)
    if last then
     local _,angle=last[i]:ToObjectSpace(cf):ToAxisAngle()
     assert(angle<math.rad(32),role)
    end
    if n%(hz/30)==0 and hz>30 then
     local _,angle=reference[math.round(n*30/hz)][i]:ToObjectSpace(cf):ToAxisAngle()
     assert(angle<.002,role)
    end
    checks+=1
   end
   if hz==30 then reference[n]=pose end
   last=pose
   distance+=cfg.Speed/hz
  end
 end
end
return {entries=#index,archived=archived,channels=checks}
