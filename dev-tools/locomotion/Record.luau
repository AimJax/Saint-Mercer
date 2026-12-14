-- Studio Play only. Record final world transforms at render time, then freeze
-- a copy at the closest frame per sample. Rendering does not feed back into play.
local p=game.Players.LocalPlayer
assert(game:GetService("RunService"):IsStudio() and p.UserId==game.CreatorId)
local c=p.Character
local r=c.PrimaryPart
local run=game:GetService("RunService")
local cam=workspace.CurrentCamera
local arch=c.Archivable
c.Archivable=true
local copy=c:Clone()
c.Archivable=arch
local parts={}
local function pair(a,b)
 for i,v in a:GetChildren() do
  local other=b:GetChildren()[i]
  if other and other.Name==v.Name then
   if v:IsA("BasePart") then parts[v]=other end
   pair(v,other)
  end
 end
end
pair(c,copy)
for _,v in copy:GetDescendants() do
 if v:IsA("BasePart") then v.Anchored=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false
 elseif v:IsA("LuaSourceContainer") or v:IsA("JointInstance") or v:IsA("Constraint") or v:IsA("Animator") then v:Destroy() end
end
local samples={}
local start
run:BindToRenderStep("RecordTravel",1500,function()
 if not start and r.AssemblyLinearVelocity.Magnitude>1 then start=os.clock() end
 local t=start and os.clock()-start or -.1
 if t>11 then run:UnbindFromRenderStep("RecordTravel");return end
 local index=math.floor(t*10+.5)+2
 local dist=math.abs((index-2)*.1-t)
 if samples[index] and samples[index].dist<dist then return end
 local row={dist=dist,view=cam.CFrame}
 for a,b in parts do row[b]=a.CFrame end
 samples[index]=row
 p:SetAttribute("NumRecorded",index)
end)
p:GetAttributeChangedSignal("ReviewFrame"):Connect(function()
 local row=samples[p:GetAttribute("ReviewFrame")]
 if not row then return end
 copy.Parent=workspace
 for a,b in row do if typeof(a)=="Instance" then a.CFrame=b end end
 run:UnbindFromRenderStep("FrozenView")
 run:BindToRenderStep("FrozenView",1800,function()
  cam.CFrame=row.view
  for v in parts do v.LocalTransparencyModifier=1 end
 end)
end)
return "ready"
