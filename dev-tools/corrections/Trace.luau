local p=game.Players.LocalPlayer
assert(game:GetService("RunService"):IsStudio() and p.UserId==game.CreatorId)
local c=p.Character
local r,h=c.PrimaryPart,c.Humanoid
local joints=require(game.ReplicatedStorage.MotionSampler).rig(c)
local start=os.clock()
local last={}
local rows={}
local f=Instance.new("Folder",p.PlayerGui)
f.Name="JointTrace"
local function flush()
 if #rows==0 then return end
 local val=Instance.new("StringValue")
 val.Name=tostring(#f:GetChildren()+1)
 val.Value=table.concat(rows,"\n")
 val.Parent=f
 table.clear(rows)
end
local conn
conn=game:GetService("RunService").PostSimulation:Connect(function()
 if f:GetAttribute("Done") or os.clock()-start>35 then conn:Disconnect() flush() return end
 local v=r.AssemblyLinearVelocity
 local a={string.format("%.4f",os.clock()-start),h:GetState().Name,h:GetAttribute("SMReviewRole") or "",h:GetAttribute("SMProne") and 1 or 0}
 local function add(n) table.insert(a,string.format("%.3f",n)) end
 add(Vector3.new(v.X,0,v.Z).Magnitude)
 add(v.Y)
 for _,part in {r,c.LeftHand,c.RightHand,c.LeftLowerArm,c.LeftLowerLeg,c.Head,c.LowerTorso} do
  local pos=part.Position
  add(pos.X) add(pos.Y) add(pos.Z)
 end
 for i=1,16 do
  local cf=i==16 and r.CFrame:ToObjectSpace(c.LeftHand.CFrame) or joints[i].Transform
  local _,angle=(last[i] or cf):ToObjectSpace(cf):ToAxisAngle()
  add(math.deg(angle)) last[i]=cf
 end
 local playing={}
 for _,t in h.Animator:GetPlayingAnimationTracks() do table.insert(playing,t.Animation.AnimationId:match("%d+") or "?") end
 table.insert(a,table.concat(playing,"|"))
 table.insert(rows,table.concat(a,","))
 if #rows>=32 then flush() end
end)
return joints[1].ClassName
