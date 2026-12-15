-- Only runs when explicitly launched via StudioTestService.
if not game.RunService:IsStudio() then return end
local test=game:GetService("StudioTestService")
if test:GetTestArgs()~="MercerAcceptance" then return end
local rs=game.ReplicatedStorage
local log={}
local done=false
local function finish(s)
	if done then return end
	done=true
	test:EndTest(game.HttpService:JSONEncode({s,log}))
end
task.delay(95,finish,"Timeout")
local r=Instance.new("RemoteEvent")
r.Name="SMTestPair"
r.Parent=rs
local ready={}
r.OnServerEvent:Connect(function(p,what,value)
	if what=="ready" then ready[p]=true end
	table.insert(log,p.Name.." "..what.." "..tostring(value or ""))
end)
local players
repeat task.wait(.1) players=game.Players:GetPlayers() until #players>=2 and ready[players[1]] and ready[players[2]]
local a,b=players[1],players[2]
local floor=Instance.new("Part")
floor.Name="AcceptanceDeck"
floor.Size=Vector3.new(120,2,120)
floor.Anchored=true
floor.Position=Vector3.new(-228,179,-525)
floor.Parent=workspace
task.wait(1)
for i,p in {a,b} do
	local c=p.Character
	c.HumanoidRootPart.CFrame=CFrame.new(-228,183.3,-510-30*(i-1))*CFrame.Angles(0,math.pi*(i-1),0)
	local shield=c:FindFirstChildOfClass("ForceField")
	if shield then shield:Destroy() end
	r:FireClient(p,"init",i,b)
end
task.wait(4)
local function shot(role)
	if not b.Character or b.Character.Humanoid.Health<=0 then return end
	r:FireClient(a,"shot",b,role)
	task.wait(.68)
	if a:GetAttribute("SMTestBlocker") then table.insert(log,"blocker "..a:GetAttribute("SMTestBlocker")) end
	table.insert(log,string.format("dist=%s %s hp=%.1f crouch=%s prone=%s",tostring(a:GetAttribute("SMTestHeadDelta")),a:GetAttribute("SMShotResult") or "-",b.Character.Humanoid.Health,tostring(b.Character.Humanoid:GetAttribute("SMCrouched")),tostring(b.Character.Humanoid:GetAttribute("SMProne"))))
end
for _=1,5 do shot("UpperTorso") end
r:FireClient(b,"Crouch")
task.wait(.75)
shot("UpperTorso")
b.Character.Humanoid.Health=100
r:FireClient(b,"Prone")
task.wait(2.2)
shot("Head")
r:FireClient(b,"Prone")
task.wait(2.2)
b.Character.Humanoid.Health=100
for _=1,4 do shot("UpperTorso") end
local previous=b.Character
local deadline=os.clock()+9
repeat task.wait(.2) until (b.Character and b.Character~=previous and b.Character:FindFirstChild("HumanoidRootPart")) or os.clock()>deadline
if b.Character and b.Character~=previous then
	task.wait(1)
	local c=b.Character
	c.HumanoidRootPart.CFrame=CFrame.new(-228,183.3,-540)*CFrame.Angles(0,math.pi,0)
	local shield=c:FindFirstChildOfClass("ForceField")
	if shield then shield:Destroy() end
	r:FireClient(b,"init",1,a)
	task.wait(2)
	r:FireClient(b,"move",1)
	task.wait(.6)
	shot("UpperTorso")
	r:FireClient(a,"move",1)
	task.wait(.55)
	r:FireClient(b,"shot",a,"UpperTorso")
	shot("UpperTorso")
	r:FireClient(b,"move",0)
	task.wait(.32)
	shot("UpperTorso")
	r:FireClient(a,"move",0)
	task.wait(.4)
	table.insert(log,string.format("final hp %.1f %.1f",a.Character.Humanoid.Health,c.Humanoid.Health))
end
task.wait(.4)
finish("Complete")
