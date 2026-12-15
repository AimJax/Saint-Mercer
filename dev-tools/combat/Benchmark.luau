-- Run on a Studio Play server. Simulate 50 body layouts, not network clients.
assert(game.RunService:IsStudio())
local G=require(game.ReplicatedStorage.CombatGeometry)
local c=game.Players:GetPlayers()[1].Character
local root=c.HumanoidRootPart
local joints=require(game.ReplicatedStorage.MotionSampler).rig(c)
local pose={}
local sizes={}
for i,n in G.names do sizes[i]=c[n].Size end
local out={}
local values={}
local total=0
for pass=1,60 do
 game.RunService.Heartbeat:Wait()
 local at=os.clock()
 for i=1,50 do
  local cf=CFrame.new((i%7-3)*4,3,-12-i*3)
  out[i]=G.frames(cf,joints,pose)
 end
 local split=os.clock()
 for j=1,10 do
  local nearest=300
  for _,frame in out do
   if math.abs(frame[1].X)<7 then
    for k=1,15 do
     local d=G.box(Vector3.new(0,3,0),-Vector3.zAxis,frame[k],sizes[k],nearest)
     if d then nearest=d end
    end
   end
  end
  if nearest<300 then total+=1 end
 end
 table.insert(values,{(split-at)*1000,(os.clock()-split)*100})
end
local result={}
for i=1,2 do
 table.sort(values,function(a,b) return a[i]<b[i] end)
 table.insert(result,{values[30][i],values[57][i]})
end
return game.HttpService:JSONEncode({total,result})
