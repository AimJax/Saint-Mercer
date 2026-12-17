if not game.RunService:IsStudio() then return end
local test=game:GetService("StudioTestService")
if test:GetTestArgs()~="AfterHoursPair" then return end
local log={}
local done=false
local function finish(msg)
	if done then return end
	done=true
	test:EndTest(game.HttpService:JSONEncode({msg,log}))
end
task.delay(90,finish,"timeout")
local r=Instance.new("RemoteFunction")
r.Name="AfterHoursPair"
r.Parent=game.ReplicatedStorage
local function run()
	local a,b
	repeat task.wait(.25) a,b=table.unpack(game.Players:GetPlayers()) until a and b and a.Character and b.Character and a.Character:FindFirstChild("HumanoidRootPart") and b.Character:FindFirstChild("HumanoidRootPart")
	table.insert(log,"two characters")
	task.wait(5)
	for i,p in {a,b} do p.Character:PivotTo(CFrame.new(-230+2*i,234,-506)) end
	task.wait(2)
	local states={}
	local function call(p,act,fields,deny)
		task.wait(.23)
		fields=fields or {}
		fields.Revision=fields.Revision or (states[p] and states[p].Revision)
		local s=r:InvokeClient(p,act,fields)
		assert(s and ((s.Error~=nil)==(deny==true)),act.." "..tostring(s and s.Error))
		states[p]=s
		return s
	end
	local function get(s,key)
		for _,i in s.Items do if i.DefinitionId==key then return i.Id end end
		error(key.." missing")
	end
	local first=call(a,"Get")
	local other=call(b,"Get")
	local bag=get(first,"backpack")
	local pistol=get(first,"pistol_9mm")
	local heavy=get(first,"revolver_heavy")
	call(b,"Inspect",{Id=bag},true)
	call(b,"Drop",{Id=pistol},true)
	call(a,"Move",{Id=pistol,X=1,Y=1,Rotated=false},true)
	table.insert(log,"private access and overlap rejected")
	call(a,"Equip",{Id=get(first,"pistol_holster"),Slot="Holster"})
	call(a,"StoreInHolster",{Id=pistol,Revision=first.Revision},true)
	call(a,"StoreInHolster",{Id=pistol})
	assert(call(a,"Draw",{Id=pistol}).HeldItem==pistol)
	local swap=call(a,"StoreInHolster",{Id=heavy})
	assert(not swap.HeldItem and swap.Holster.Items[1].Id==heavy and get(swap,"pistol_9mm")==pistol)
	assert(call(a,"Draw",{Id=heavy}).HeldItem==heavy)
	assert(not call(a,"Holster").HeldItem)
	table.insert(log,"stale denial, drawn swap and holster")
	call(a,"Equip",{Id=get(first,"armor_carrier"),Slot="Armor"})
	local content=call(a,"Inspect",{Id=bag}).Inspected
	local plate=get(content,"armor_plate")
	call(a,"QuickTransfer",{Id=plate})
	call(a,"InstallPlate",{Id=plate})
	require(script.Parent.ItemService).SetCondition(plate,40)
	local spare=get(states[a].Inspected,"armor_plate")
	call(a,"QuickTransfer",{Id=spare})
	local after=call(a,"ReplacePlate",{Id=spare})
	assert(after.Armor.Items[1].Id==spare and get(after,"armor_plate")==plate)
	table.insert(log,"plate exchange")
	call(a,"QuickTransfer",{Id=plate})
	call(a,"Drop",{Id=bag})
	call(b,"Equip",{Id=get(other,"backpack"),Slot="Backpack"})
	call(b,"Equip",{Id=get(other,"armor_carrier"),Slot="Armor"})
	local left=call(a,"Inspect",{Id=bag})
	local right=call(b,"Inspect",{Id=bag})
	assert(left.Inspected.Id==right.Inspected.Id)
	local moved=call(b,"QuickTransfer",{Id=plate})
	assert(get(moved,"armor_plate")==plate)
	local denied=call(a,"QuickTransfer",{Id=plate},true)
	assert(not denied.Inspected.Items[1] and denied.Revision>left.Revision)
	table.insert(log,"shared viewers, single winner, stale rejection")
	call(b,"QuickTransfer",{Id=plate})
	task.wait(.5)
	assert(r:InvokeClient(b,"Pickup"))
	task.wait(.8)
	local received=call(b,"Get")
	assert(get(received,"backpack")==bag)
	assert(get(call(b,"Inspect",{Id=bag}).Inspected,"armor_plate")==plate)
	call(a,"Inspect",{Id=bag},true)
	table.insert(log,"pickup retained plate and revoked access")
end
local ok,reason=pcall(run)
finish(ok and "PASS" or tostring(reason))
