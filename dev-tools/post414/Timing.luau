local g=require(game.ReplicatedStorage.CombatGeometry)
local out={}
for _,fps in {15,30,60,120,240} do
 local s={} local maxTurn=0 local last
 local pivot=Vector3.zero local tip=CFrame.new(.35,0,-2)
 local start=os.clock()
 for i=1,fps*3 do
  local t=i/fps
  local view=CFrame.Angles(math.sin(4*t)*.2,math.sin(t)*.28,0)*CFrame.new(3,.6,6.8)
  local sample={camera=view,dt=1/fps}
  local goal=view.Position+view.LookVector*(t>1 and t<2 and 7 or 110)
  local rot=g.presentation(pivot,tip,goal,sample,CFrame.identity,s)
  local same=g.presentation(pivot,tip,goal,sample,CFrame.identity,s)
  assert(rot.LookVector:Angle(same.LookVector)<.0001)
  if last then maxTurn=math.max(maxTurn,math.deg(last:Angle(rot.LookVector))) end
  last=rot.LookVector
 end
 out[tostring(fps)]={maxTurn,(os.clock()-start)*1e6/(6*fps)}
end
return game.HttpService:JSONEncode(out)
