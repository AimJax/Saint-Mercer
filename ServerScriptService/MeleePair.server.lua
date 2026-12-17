if not game.RunService:IsStudio() then return end
local t=game:GetService("StudioTestService")
if t:GetTestArgs()~="MeleePair" then return end
local log={}
local function finish(msg)
	table.insert(log,msg)
	t:EndTest(game.HttpService:JSONEncode(log))
end
task.delay(55,finish,"timeout")
local v=Instance.new("RemoteFunction")
v.Name="SMBoxPair" v.Parent=game.ReplicatedStorage
local a,b
repeat task.wait(.25) a,b=table.unpack(game.Players:GetPlayers()) until a and b and a.Character and b.Character and a.Character:FindFirstChild("HumanoidRootPart") and b.Character:FindFirstChild("HumanoidRootPart")
task.wait(4)
local x,y=a.Character,b.Character
local function reset()
	for i,c in {x,y} do
		local ff=c:FindFirstChildOfClass("ForceField")
		if ff then ff:Destroy() end
		c:PivotTo(CFrame.new(-228,264,-500-3*(i-1))*CFrame.Angles(0,(i-1)*math.pi,0))
	end
	task.wait(.45)
end
local function record(name)
	task.wait(.55)
	table.insert(log,string.format("%s %.1f %.1f %s %s",name,x.Humanoid.Health,y.Humanoid.Health,a:GetAttribute("SMFightTrace") or "-",b:GetAttribute("SMFightTrace") or "-"))
end
reset()
v:InvokeClient(b,"Face")
v:InvokeClient(a,"Menu")
v:InvokeClient(a,"Punch") record("menu")
v:InvokeClient(a,"Resume")
v:InvokeClient(a,"Invalid") record("invalid")
task.spawn(function() v:InvokeClient(a,"Punch") end)
v:InvokeClient(b,"Punch") record("trade")
y.HumanoidRootPart.CFrame=CFrame.new(y.HumanoidRootPart.Position)*CFrame.Angles(0,math.pi,0)
v:InvokeClient(b,"Guard") task.wait(.25)
local function axis()
	table.insert(log,tostring(y.Humanoid:GetAttribute("SMGuard")).." / "..tostring(y.HumanoidRootPart.CFrame.LookVector).." / "..tostring(y.Humanoid:GetAttribute("SMStamina")))
end
axis()
v:InvokeClient(a,"Punch") record("block") axis()
v:InvokeClient(b,"Back")
y.HumanoidRootPart.CFrame=CFrame.new(y.HumanoidRootPart.Position)
task.wait(.4)
v:InvokeClient(a,"Punch") record("behind") axis()
v:InvokeClient(b,"Down")
local wall=Instance.new("Part")
wall.Size=Vector3.new(6,6,.25) wall.Anchored=true wall.Position=Vector3.new(-228,264,-501.5) wall.Parent=workspace
task.wait(.35)
v:InvokeClient(a,"Punch") record("wall")
wall:Destroy()
reset()
local old=y.Archivable y.Archivable=true
local npc=y:Clone() y.Archivable=old
for _,o in npc:GetDescendants() do if o:IsA("LuaSourceContainer") then o:Destroy() end end
npc.HumanoidRootPart.Anchored=true
npc:PivotTo(CFrame.new(-225.7,264,-502.6))
npc.Parent=workspace
v:InvokeClient(a,"Punch") record("crowd")
table.insert(log,"other "..npc.Humanoid.Health)
npc:Destroy()

v:InvokeClient(b,"Draw") task.wait(.5)
v:InvokeClient(b,"Punch") record(b:GetAttribute("SMHeldKind") or "equipment")
y.Humanoid.Health=5
v:InvokeClient(a,"Punch") record("KO")
table.insert(log,"ragdoll "..tostring(y.Humanoid:GetAttribute("SMRagdolled")))
task.wait(game.Players.RespawnTime+1)
finish("respawn "..tostring(b.Character~=y and b.Character.Humanoid.Health>0))