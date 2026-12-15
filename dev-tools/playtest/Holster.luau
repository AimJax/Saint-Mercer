-- Owner QA Play client with an equipped sidearm and the second in personal storage.
assert(game.RunService:IsStudio() and game.PlaceId==133351465612805)
local player=game.Players.LocalPlayer
local remote=game.ReplicatedStorage.SMInventory
local s=remote:InvokeServer("Get")
local a=s.Holster.Items[1].Id
local b,bad
for _,item in s.Items do
	if item.DefinitionId=="pistol_9mm" or item.DefinitionId=="revolver_heavy" then b=item.Id end
	if item.DefinitionId=="flashlight" then bad=item.Id end
end
assert(b and bad and a~=b)
local holster=s.Equipped.Holster.Id
local function check()
	local n,m=0,0
	for _,storage in {s,s.Holster or {},s.Inspected or {},s.Backpack or {}} do
		for _,item in storage.Items or {} do
			if item.Id==a then n+=1 elseif item.Id==b then m+=1 end
		end
	end
	assert(n==1 and m==1,"Ownership")
end
local function act(action,id,extra,reject)
	task.wait(.2)
	local req=extra or {}
	req.Revision=req.Revision or s.Revision
	req.Id=id
	s=remote:InvokeServer(action,req)
	assert((s.Error~=nil)==(reject==true),action.." "..tostring(s.Error))
end
act("Draw",a)
assert(s.HeldItem==a)
local stale=s.Revision
act("StoreInHolster",b)
assert(not s.HeldItem and s.Holster.Items[1].Id==b and not player.Character:FindFirstChild("SMHeldItem"))
check()
act("StoreInHolster",a,{Revision=stale},true)
act("StoreInHolster",bad,nil,true)
assert(s.Holster.Items[1].Id==b)
act("QuickTransfer",a)
assert(s.Holster.Items[1].Id==a)
check()
act("Unequip",nil,{Slot="Holster"})
act("Inspect",holster)
check()
act("StoreInBag",b,{Target=holster})
assert(s.Inspected.Items[1].Id==b)
check()
act("QuickTransfer",b)
assert(#s.Inspected.Items==0)
check()
act("StoreInHolster",a,{Container=s.Inspected.Id})
act("QuickTransfer",b)
assert(s.Inspected.Items[1].Id==b)
check()
act("Equip",holster,{Slot="Holster"})
check()
assert(s.Holster.Items[1].Id==b and not s.Inspected)
return "PASS "..player:GetAttribute("SMSidearmName")
