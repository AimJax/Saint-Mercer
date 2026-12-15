-- Run in a disposable Studio Play server. Isolated test containers only.
assert(game.RunService:IsStudio())
local C=require(game.ServerScriptService.ContainerService)
local I=require(game.ServerScriptService.ItemService)
local a=C.Create("Personal")
local b=C.Create("PistolHolster")
local layout={}
local first
for y=1,6 do
	for x=1,8,2 do
		local id=I.Create("pistol_9mm").Id
		layout[id]={X=x,Y=y,Rotated=false}
		first=first or id
	end
end
local old=I.Create("revolver_heavy")
assert(C.Replace(a,layout))
assert(C.Replace(b,{[old.Id]={X=1,Y=1,Rotated=false}}))
assert(not C.FindFree(a,old))
assert(not C.Transfer(b,a,old.Id,1,1,false))
assert(C.GetLocation(old.Id)==b and C.GetLocation(first)==a)
for i=1,100 do
	local incoming=i%2==1 and first or old.Id
	assert(C.StoreSidearm(a,b,incoming))
	assert(not C.StoreSidearm(a,b,incoming))
	assert(C.GetLocation(incoming)==b and #C.Snapshot(a).Items==24 and #C.Snapshot(b).Items==1)
end
assert(C.GetLocation(old.Id)==b and C.GetLocation(first)==a)
return "PASS 100 swaps at capacity"
