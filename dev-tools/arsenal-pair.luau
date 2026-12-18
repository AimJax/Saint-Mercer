-- Run from a Studio plugin in Edit mode on Proving Grounds only.
assert(game.PlaceId==133351465612805 and game.RunService:IsStudio() and not game.RunService:IsRunning())
local scripts={}
local function setup(parent,class,src)
	assert(not parent:FindFirstChild("ArsenalQA"))
	local m=Instance.new(class)
	table.insert(scripts,m)
	m.Name="ArsenalQA"
	m.Source=src
	m.Parent=parent
end
local ok,result=pcall(function()
	setup(game.ServerScriptService,"Script",[==[if not game.RunService:IsStudio() then return end
local test=game:GetService("StudioTestService")
if test:GetTestArgs()~="ArsenalQA" then return end
local log={}
local function finish(msg) test:EndTest(game.HttpService:JSONEncode({msg,log})) end
task.delay(230,finish,"timeout")
local r=Instance.new("RemoteFunction")
r.Name="ArsenalQA"
r.Parent=game.ReplicatedStorage
local function run()
	local a,b
	repeat task.wait(.25) a,b=table.unpack(game.Players:GetPlayers()) until a and b and a.Character and b.Character and a.Character.PrimaryPart and b.Character.PrimaryPart
	task.wait(5)
	local function call(p,act,data)
		task.wait(.22)
		local value=r:InvokeClient(p,act,data)
		for i=1,6 do
			if type(value)~="table" or value.Error~="Slow down" then break end
			task.wait(.28)
			value=r:InvokeClient(p,act,data)
		end
		return value
	end
	for i,p in {a,b} do
		assert(call(p,"Empty"))
		p.Character:PivotTo(CFrame.new(-609+2*i,99.5,91))
	end
	task.wait(2)
	for _,p in {a,b} do call(p,"Open") end
	local function find(s,id)
		for _,v in s.Items do if v.DefinitionId==id then return v.Id end end
		error("Missing "..id)
	end
	local function act(p,name,id,s)
		local state=s or call(p,"Get")
		local x=call(p,name,{Id=id,Revision=state.Revision,Slot=name=="Equip" and "Sling" or nil})
		assert(not x.Error,name.." "..tostring(x.Error))
		return x
	end
	local function take(p,key)
		local s=call(p,"Get")
		local id=find(s.Inspected,key)
		act(p,"QuickTransfer",id,s)
		return id
	end
	local sa,sb=call(a,"Get"),call(b,"Get")
	assert(#sa.Inspected.Items==42 and sa.Inspected.Id==sb.Inspected.Id)
	local race=find(sa.Inspected,"backup")
	act(a,"QuickTransfer",race,sa)
	assert(call(b,"QuickTransfer",{Id=race,Revision=sb.Revision}).Error)
	call(b,"Restock Arsenal")
	assert(#call(b,"Get").Inspected.Items==42)
	table.insert(log,"two viewers, stale denied, restocked")
	local profiles=require(game.ReplicatedStorage.WeaponDefinitions)
	local sling=take(b,"weapon_sling")
	act(b,"Equip",sling,call(b,"Get"))
	for i,key in {"pistol_9mm","duty","revolver_heavy","premium","backup","budget","test_rifle","patrol","heavy","field","compact","salvage"} do
		local p=i%2==1 and a or b
		local other=p==a and b or a
		local def=profiles[key]
		local id=take(p,key)
		take(p,def.Magazine or def.Ammo)
		act(p,"Draw",id)
		task.wait(.95)
		local view=call(other,"View",p)
		call(p,"Fire",{id})
		task.wait(.4)
		local status=p:GetAttribute("SMShotResult")
		local spent=p:GetAttribute("SMRounds")==def.Capacity-1
		call(p,"Fire",{id,"Reload"})
		task.wait(def.ReloadTime+.45)
		local full=p:GetAttribute("SMRounds")==def.Capacity
		table.insert(log,{key,view,status,spent,full})
		act(p,"Holster")
		if key=="patrol" then act(p,"StoreInSling",id) end
	end
	call(b,"Fire",{race})
	task.wait(.35)
	table.insert(log,"foreign "..tostring(b:GetAttribute("SMShotResult")))
	local ax,bx=find(call(a,"Get"),"pistol_9mm"),find(call(b,"Get"),"duty")
	act(a,"Draw",ax)
	act(b,"Draw",bx)
	for i,p in {a,b} do
		local pos=Vector3.new(-591,99.5,45+i*13)
		p.Character:PivotTo(CFrame.lookAt(pos,pos+Vector3.zAxis*(i==1 and 1 or -1)))
	end
	task.wait(1.3)
	for _,p in {a,b} do
		local f=p.Character:FindFirstChildOfClass("ForceField")
		if f then f:Destroy() end
	end
	task.wait(.7)
	local function fire(p,id,target) r:InvokeClient(p,"Fire",{id,target}) end
	task.spawn(fire,a,ax,b.Character.UpperTorso.Position)
	task.spawn(fire,b,bx,a.Character.UpperTorso.Position)
	task.wait(.5)
	table.insert(log,{a:GetAttribute("SMShotResult"),b:GetAttribute("SMShotResult"),a.Character.Humanoid.Health,b.Character.Humanoid.Health})
	call(a,"Fire",{ax,{}})
	task.wait(.3)
	table.insert(log,"malformed "..tostring(a:GetAttribute("SMShotResult")))
	act(a,"Holster")
	act(b,"Holster")
	a.Character:PivotTo(CFrame.new(-591,99.5,56))
	task.wait(1.1)
	act(a,"Drop",race)
	task.wait(.5)
	local dropped=workspace.SMWorldItems:FindFirstChild("Pocket Compact")
	assert(dropped)
	a.Character:PivotTo(CFrame.new(-591,99.5,41))
	b.Character:PivotTo(CFrame.new(dropped.Position+Vector3.new(0,2.9,3)))
	task.wait(.6)
	table.insert(log,{tostring(dropped.Position),tostring(dropped.DroppedWeapon.PrimaryPart.Position),tostring(b.Character.PrimaryPart.Position)})
	call(b,"Pickup","Pocket Compact")
	task.wait(.45)
	table.insert(log,"claimed "..tostring(not dropped.Parent))
	task.wait(.8)
	assert(find(call(b,"Get"),"backup")==race)
	table.insert(log,"drop pickup retained id")

end
local ok,err=pcall(run)
finish(ok and "done" or tostring(err))]==])
	setup(game.StarterPlayer.StarterPlayerScripts,"LocalScript",[==[if not game.RunService:IsStudio() then return end
local r=game.ReplicatedStorage
local p=game.Players.LocalPlayer
local remote=r:WaitForChild("ArsenalQA",25)
if not remote then return end
local seq=10000
remote.OnClientInvoke=function(action,data)
	if action=="Empty" then
		assert(r.SMInventoryLab:InvokeServer("Enter"))
		task.wait(.55)
		return r.SMInventoryLab:InvokeServer("Empty")
	elseif action=="Open" or action=="Restock Arsenal" or action=="Pickup" then
		local folder=workspace.SMWorldItems
		local prompt=action=="Pickup" and folder[data]:FindFirstChildOfClass("ProximityPrompt") or folder["Arsenal Supply Crate"][action=="Open" and "InspectBag" or action]
		prompt:InputHoldBegin()
		task.wait(prompt.HoldDuration+.25)
		prompt:InputHoldEnd()
		task.wait(.45)
		return true
	elseif action=="Fire" then
		local root=p.Character.HumanoidRootPart
		local id=data[1]
		seq+=1
		r.SMWeaponStance:FireServer(id,"Aiming")
		r.SMWeaponFire:FireServer(id,data[2] or root.Position+root.CFrame.LookVector*70,seq,workspace:GetServerTimeNow())
		return true
	elseif action=="View" then
		local m=data.Character:FindFirstChild("SMHeldItem")
		return m and m:FindFirstChild("Muzzle",true) and (m:FindFirstChild("Body") and "mesh" or "parts") or "missing"
	end
	return r.SMInventory:InvokeServer(action,data)
end]==])
	return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2,"ArsenalQA")
end)
for _,m in scripts do m:Destroy() end
assert(ok,tostring(result))
print(result)
local report=game.HttpService:JSONDecode(result)
assert(report[1]=="done",report[1])
local tested=0
for _,entry in report[2] do
	if type(entry)=="table" and type(entry[4])=="boolean" then
		assert(entry[2]=="mesh" and entry[4] and entry[5],entry[1])
		tested+=1
	end
end
assert(tested==12)
