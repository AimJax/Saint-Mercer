local p=game.Players.LocalPlayer
assert(game:GetService("RunService"):IsStudio() and p.UserId==game.CreatorId)
local c=p.Character
local h,r=c.Humanoid,c.HumanoidRootPart
h:SetAttribute("SMTrace",true)
local f=Instance.new("Folder",p.PlayerGui)
f.Name="GaitTrace"
local run=game:GetService("RunService")
local start=os.clock()
local names={}
for n,v in require(game.ReplicatedStorage.AnimationConfig) do if type(v)=="table" then names[v.Id]=n end end
local rows={}
local function flush()
 local t=Instance.new("StringValue")
 t.Name=tostring(#f:GetChildren()+1)
 t.Value=table.concat(rows,"\n")
 t.Parent=f
 table.clear(rows)
end
local function num(v) return string.format("%.4f",v) end
local conn
conn=run.PostSimulation:Connect(function()
 if not f.Parent or f:GetAttribute("Done") or os.clock()-start>45 then conn:Disconnect();h:SetAttribute('SMTrace',nil);flush();return end
 local a={num(os.clock()-start),h:GetAttribute("SMReviewRole") or "",h:GetAttribute("SMTargetSpeed") or 0,h:GetAttribute("SMProne") and "P" or h:GetAttribute("SMCrouched") and "C" or "S",0 --[[ retired column retained for baseline CSV ]],p:GetAttribute("SMWeaponState") or ""}
 local v=r.AssemblyLinearVelocity
 table.insert(a,num(Vector3.new(v.X,0,v.Z).Magnitude))
 for _,q in {r.Position,c.RightFoot.Position,c.LeftFoot.Position,c.LowerTorso.Position,c.Head.Position,workspace.CurrentCamera.Focus.Position} do
  for _,x in {q.X,q.Y,q.Z} do table.insert(a,num(x)) end
 end
 for _,j in {c.RightUpperLeg.RightHip,c.RightLowerLeg.RightKnee,c.UpperTorso.Waist,c.RightUpperArm.RightShoulder} do
  for _,x in {j.Transform:ToOrientation()} do table.insert(a,num(math.deg(x))) end
 end
 table.insert(a,h:GetAttribute("SMBlendTrace") or "")
 local anim={}
 for _,t in h.Animator:GetPlayingAnimationTracks() do
  local n=names[t.Animation.AnimationId:match("%d+")]
  if n and t.Length>0 then table.insert(anim,n..":"..num(t.TimePosition/t.Length)..":"..num(t.WeightCurrent)) end
 end
 table.insert(a,table.concat(anim,"|"))
 table.insert(rows,table.concat(a,","))
 if #rows>=24 then flush() end
end)
return "recording"
