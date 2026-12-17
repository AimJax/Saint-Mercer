-- Build one sanitized display copy per supported item from the existing equipment factories.
local rs=game.ReplicatedStorage
local defs=require(rs:WaitForChild("ItemDefinitions"))
local items=require(script.Parent.ItemService)
local bags=require(script.Parent.BackpackService)
local equipment=require(script.Parent.EquipmentVisualService)
local held=require(script.Parent.HeldItemService)
local library=Instance.new("Folder")
library.Name="SMItemViews"
local rig=Instance.new("Model")
local h=Instance.new("Humanoid")
h.RequiresNeck=false
h.Parent=rig
for _,name in {"UpperTorso","LowerTorso","RightHand"} do
	local anchor=Instance.new("Part")
	anchor.Name=name
	anchor.Size=name=="RightHand" and Vector3.new(.5,.3,1) or Vector3.new(2,1.6,1)
	anchor.CFrame=CFrame.identity
	anchor.Parent=rig
end
local function save(model,key)
	if not model then return end
	model.PrimaryPart=nil
	for _,o in model:GetDescendants() do
		if o:IsA("BasePart") then o.Anchored=true
		elseif not (o:IsA("DataModelMesh") or o:IsA("Model") or o:IsA("SurfaceAppearance") or o:IsA("Decal")) then o:Destroy() end
	end
	model.Name=key
	model.Parent=library
end
for key,d in defs do
	if d.HoldType then
		if held.Attach(rig,d.HoldType,d.WeaponProfile) then save(rig.SMHeldItem,key) end
	elseif d.EquipmentSlot then
		local v=items.Create(key)
		if d.EquipmentSlot=="Backpack" then
			bags.Attach(rig,v.Id)
			save(rig.SMBackpack,key)
		else
			equipment.Refresh(rig,{[d.EquipmentSlot]=v.Id})
			save(rig:FindFirstChild("SMEquipment_"..d.EquipmentSlot),key)
		end
		items.Destroy(v.Id)
	end
end
rig:Destroy()
library.Parent=rs
