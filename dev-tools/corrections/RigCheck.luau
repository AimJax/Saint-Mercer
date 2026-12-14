-- Play-only compatibility check on the disposable F8 character copy.
local rs=game.ReplicatedStorage
local p=game.Players.LocalPlayer
assert(game:GetService("RunService"):IsStudio() and p.UserId==game.CreatorId)
local view=p.PlayerGui.SMAnimationReview.Frame.ViewportFrame
local rig=view.WorldModel:GetChildren()[1]
local sam=require(rs.MotionSampler)
local real=sam.rig(p.Character)
local original=sam.rig(rig)
for i,j in original do
 assert(j:IsA("AnimationConstraint"))
 local motor=Instance.new("Motor6D")
 motor.Name=j.Name
 motor.Part0=j.Attachment0.Parent
 motor.Part1=j.Attachment1.Parent
 motor.C0=j.Attachment0.CFrame
 motor.C1=j.Attachment1.CFrame
 j:Destroy()
 motor.Parent=motor.Part1
end
local motors=sam.rig(rig)
local checks=0
local largest=0
for role,data in require(rs.MotionData) do
 if role:find("Crawl") or role:find("Prone") or role=="FistsFall" or role=="JumpFlight" or role=="Touchdown" then
  local clip=sam.decode(data)
  for n=0,24 do
   local pose={}
   sam.sample(clip,n*clip.length/24,pose)
   for i,j in motors do
    assert(j:IsA("Motor6D"))
    j.Transform=pose[i] or CFrame.identity
    local a=real[i]
    local x=a.Attachment0.CFrame*(pose[i] or CFrame.identity)*a.Attachment1.CFrame:Inverse()
    local y=j.C0*j.Transform*j.C1:Inverse()
    local _,angle=x:ToObjectSpace(y):ToAxisAngle()
    largest=math.max(largest,math.abs(angle),(x.Position-y.Position).Magnitude)
    checks+=1
   end
  end
 end
end
assert(largest<.001,tostring(largest))
return {checks,largest}
