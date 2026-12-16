-- Client Play probe, active only during QA
local p=game.Players.LocalPlayer
local c=p.Character
local r,h=c.HumanoidRootPart,c.Humanoid
local run=game.RunService
local cam=workspace.CurrentCamera
local last,prev,t0,stats
local function deg(x) return math.deg(x) end
local function rd(x) return math.round(x*1000)/1000 end
function _G.resetMetrics()
 last,prev=nil,nil
 t0=os.clock()
 stats={min=99,max=-99,angle=0,step=0,relativeStep=0,n=0,displacement=0,waist=0}
end
_G.resetMetrics()
function _G.metrics()
 local t=table.clone(stats)
 t.fps=t.n/(os.clock()-t0)
 t.head=t.max-t.min
 t.prone=h:GetAttribute("SMProne")
 t.low=h:GetAttribute("SMCrouched")
 t.speed=r.AssemblyLinearVelocity.Magnitude
 t.z=r.Position.Z
 t.aim=p:GetAttribute("SMWeaponState")
 for k,v in t do if type(v)=="number" then t[k]=rd(v) end end
 return game.HttpService:JSONEncode(t)
end
run:BindToRenderStep("Post414Measure",2020,function()
 local m=c:FindFirstChild("SMHeldItem")
 local tip=m and m:FindFirstChild("Muzzle",true)
 if not tip then return end
 local v=tip.WorldCFrame.LookVector
 local rel=cam.CFrame:VectorToObjectSpace(v)
 local head=c.Head.Position.Y-r.Position.Y
 local s=stats
 s.n+=1
 s.min=math.min(s.min,head)
 s.max=math.max(s.max,head)
 s.angle=math.max(s.angle,deg(v:Angle(cam.CFrame.LookVector)))
 if last then
  s.step=math.max(s.step,deg(last:Angle(v)))
  s.relativeStep=math.max(s.relativeStep,deg(prev:Angle(rel)))
 end
 last,prev=v,rel
end)
function _G.sweep(duration)
 local now=os.clock()
 run:BindToRenderStep("QAspin",201,function()
  local t=(os.clock()-now)/duration
  if t>=1 then run:UnbindFromRenderStep("QAspin") return end
  local u=math.sin(2*math.pi*t)
  local a=math.rad(38)*u
  local b=math.rad(14)*math.sin(4*math.pi*t)
  local cf=CFrame.Angles(0,a,0)*CFrame.Angles(b,0,0)
  cam.CFrame=CFrame.new(r.Position+cf:VectorToWorldSpace(Vector3.new(3.15,1.6,6.8)))*cf
 end)
end
return _G.metrics()
