-- Open the Studio owner review (F8) in a fresh session before running.
local rs=game.ReplicatedStorage
local p=game.Players.LocalPlayer
assert(game:GetService("RunService"):IsStudio() and p.UserId==game.CreatorId)
local panel=p.PlayerGui.SMAnimationReview.Frame
local view=panel.ViewportFrame
local rig=view.WorldModel:GetChildren()[1]
local sam=require(rs.MotionSampler)
local data=require(rs.MotionData)
local joints=sam.rig(rig)
local clips={}
for _,name in {"JumpFlight","FistsFall","Touchdown","CrawlForward","CrawlBackward","CrawlLeft","CrawlRight","LandingRoll","LadderMount","LadderDismount","VehicleEnter","VehicleExit"} do
 local key="SM_"..name.."_CorrectionsV2"
 local encoded=data[name] or rs.SMReview:InvokeServer(key)
 local clip=sam.decode(encoded)
 table.insert(clips,{name,clip,name:find("Crawl") and 2 or 1})
end
local label=Instance.new("TextLabel",view)
label.BackgroundTransparency=1
label.TextColor3=Color3.new(1,1,1)
label.Size=UDim2.fromScale(1,.12)
label.TextSize=21
label.Font=Enum.Font.GothamMedium
local run=game:GetService("RunService")
task.spawn(function()
 while not panel:GetAttribute("Start") do task.wait() end
 for _,row in clips do
  local name,clip,n=table.unpack(row)
  local side=name:find("Crawl") and .74 or 1.11
  view.CurrentCamera.CFrame=CFrame.lookAt(Vector3.new(-10*math.sin(side),2,-10*math.cos(side)),Vector3.new(0,-.4,0))
  label.Text=name.."    /    1×"
  local start=os.clock()
  repeat
   run.PreSimulation:Wait()
   local t=os.clock()-start
   local pose={}
   sam.sample(clip,t>=n*clip.length and clip.length or t%clip.length,pose)
   for i,j in joints do j.Transform=pose[i] end
  until t>=n*clip.length
  task.wait(.22)
 end
 panel:SetAttribute("End",true)
end)
return {view.AbsolutePosition,view.AbsoluteSize,game.GuiService:GetGuiInset()}
