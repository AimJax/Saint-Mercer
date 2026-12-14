-- Studio client, fresh QA Play session with starter items only.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==133351465612805)
local p=game.Players.LocalPlayer
assert(p and p.UserId==game.CreatorId)
local rs=game.ReplicatedStorage
local remote=rs.SMInventory
local snapshot=remote:InvokeServer("Get")
assert(snapshot and snapshot.Revision==0,"Use a fresh QA Play session")
local events={}
local conn=rs.SMItemMotion.OnClientEvent:Connect(function(_,name) table.insert(events,name) end)
local function act(action,key,slot)
	task.wait(.27)
	local id
	for _,source in {snapshot,snapshot.Backpack or {},snapshot.Armor or {}} do
		for _,item in source.Items or {} do if item.DefinitionId==key then id=item.Id;break end end
		if id then break end
	end
	assert(id,key)
	snapshot=remote:InvokeServer(action,{Id=id,Revision=snapshot.Revision,Slot=slot})
	if snapshot.Error then table.insert(events,snapshot.Error) end
end
act("Equip","pistol_holster","Holster")
act("StoreInHolster","pistol_9mm")
act("Equip","weapon_sling","Sling")
act("StoreInSling","test_rifle")
act("Equip","armor_carrier","Armor")
act("Equip","backpack","Backpack")
act("InstallPlate","armor_plate")
act("AssignHotbar","flashlight",1)
act("AssignHotbar","armor_plate",2)
task.wait(.35)
conn:Disconnect()
-- Print a ready-to-run server command for this disposable session only.
assert(snapshot.Armor.Items[1])
print(string.format([==[
-- Studio Server Command Bar after InventoryFixture. Temporary script uses the server VM.
assert(game:GetService("RunService"):IsStudio() and game.PlaceId==133351465612805)
local owner=assert(game.Players:GetPlayerByUserId(game.CreatorId))
local fixture=Instance.new("Script")
fixture.Name="QAPlateCondition"
fixture.Source=[[
local items=require(game.ServerScriptService.ItemService)
local id=script:GetAttribute("PlateId")
assert(items.Get(id).DefinitionId=="armor_plate")
assert(items.SetCondition(id,60))
script:SetAttribute("Ready",true)
]]
local id=%q
fixture:SetAttribute("PlateId",id)
fixture.Parent=game.ServerScriptService
task.wait(.5)
local ok=fixture:GetAttribute("Ready")
fixture:Destroy()
assert(ok)

]==],snapshot.Armor.Items[1].Id))
return {events,snapshot.Revision,snapshot.Armor,p:GetAttribute("SMSidearmName"),p:GetAttribute("SMPrimaryName")}
