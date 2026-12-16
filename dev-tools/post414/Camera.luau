-- Client Play after drawing and aiming in the empty Studio lane
local p=game.Players.LocalPlayer
local c=p.Character
local r=c.HumanoidRootPart
local tip=c.SMHeldItem:FindFirstChild("Muzzle",true)
local cam=workspace.CurrentCamera
local run=game.RunService
local log={}
assert(p:GetAttribute("SMWeaponState")=="Aiming")
local start=os.clock()
local duration=7
run:BindToRenderStep("ControlledPan",201,function()
 local t=math.clamp((os.clock()-start-.6)/duration,0,1)
 local q=2*math.pi*t*t*3
 local cf=CFrame.Angles(0,math.rad(36)*math.sin(q),0)*CFrame.Angles(math.rad(11+9*math.sin(1.5*q)),0,0)
 cam.CFrame=CFrame.new(r.Position+cf:VectorToWorldSpace(Vector3.new(3.15,1.6,6.8)))*cf
end)
local conn=run.RenderStepped:Connect(function()
 local t=os.clock()-start-.6
 if t<=0 or t>=duration then return end
 local v=cam.CFrame:VectorToObjectSpace(tip.WorldCFrame.LookVector)
 table.insert(log,{math.round(t*1000),math.round(1000*math.deg(math.asin(v.Y))),math.round(1000*math.deg(math.atan2(v.X,-v.Z)))})
end)
task.wait(duration+.7)
conn:Disconnect()
run:UnbindFromRenderStep("ControlledPan")
return game.HttpService:JSONEncode(log)
