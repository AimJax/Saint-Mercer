local RunService=game:GetService("RunService")
if not RunService:IsStudio() then return end
local C=require(script.Parent:WaitForChild("ContainerService"))
local I=require(script.Parent:WaitForChild("ItemService"))
local ids,items={},{}
local passed=0
local function check(v,label) assert(v,label);passed+=1 end
local function container(kind)
	local id=assert(C.Create(kind,"test"))
	table.insert(ids,id)
	return id
end
local function item(kind,quantity)
	local value=assert(I.Create(kind,quantity))
	table.insert(items,value.Id)
	return value
end
local ok,err=pcall(function()
	local a,b=container("Personal"),container("StandardBackpack")
	local med,water,bag=item("medkit"),item("water_bottle"),item("backpack")
	check(a~=b,"Unique container IDs")
	check(C.Create("invalid")==nil,"Unknown container type")
	check(C.Snapshot(a).Width==8 and C.Snapshot(a).Height==6,"Personal dimensions")
	check(C.Snapshot(b).Width==6 and C.Snapshot(b).Height==5,"Bag dimensions")
	check(C.Replace(a,{[med.Id]={X=1,Y=1,Rotated=false}}),"Initial placement")
	check(C.GetLocation(med.Id)==a,"Ownership index")
	check(not C.Replace(b,{[med.Id]={X=1,Y=1,Rotated=false}}),"Duplicate ownership rejected")
	check(not C.Transfer(a,b,med.Id,6,5,false),"Out of bounds transfer rejected")
	check(C.GetLocation(med.Id)==a,"Failed transfer preserves source")
	check(C.Transfer(a,b,med.Id,1,1,false),"Cross-container transfer")
	check(C.GetLocation(med.Id)==b and #C.Snapshot(a).Items==0,"Source removed")
	check(not C.Replace(b,{[med.Id]={X=1,Y=1,Rotated=false},[water.Id]={X=2,Y=2,Rotated=false}}),"Overlap rejected")
	check(#C.Snapshot(b).Items==1,"Failed replacement preserves contents")
	check(C.Replace(a,{[water.Id]={X=1,Y=1,Rotated=false},[bag.Id]={X=3,Y=1,Rotated=false}}),"Personal storage accepts bag")
	check(not C.Transfer(a,b,bag.Id,3,1,false),"Bag nesting rejected")
	check(C.Transfer(a,b,water.Id,3,1,true),"Rotated transfer")
	check(math.abs(C.Snapshot(b).Weight-1.3)<.00001,"Container weight")
	local positions=C.GetPositions(b)
	positions[med.Id].X=99
	check(C.GetPositions(b)[med.Id].X==1,"Position snapshots isolated")
	check(not C.Destroy(b),"Nonempty container destruction rejected")
	check(C.Transfer(b,a,med.Id,1,1,false),"Return transfer")
end)
for _,id in ipairs(ids) do C.Replace(id,{});C.Destroy(id) end
for _,id in ipairs(items) do I.Destroy(id) end
if not ok then error("[ContainerFramework] FAIL after "..passed.." checks: "..tostring(err)) end
print("[ContainerFramework] PASS: "..passed.."/20 checks")
