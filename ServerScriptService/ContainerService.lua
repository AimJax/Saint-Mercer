local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Items = require(script.Parent:WaitForChild("ItemService"))
local Definitions = require(RS:WaitForChild("ItemDefinitions"))
local Types = require(RS:WaitForChild("ContainerDefinitions"))
local Service = {}
local containers, locations = {}, {}
local function integer(n)
	return type(n)=="number" and n>=1 and n<=120 and n%1==0
end
local function dimensions(item, rotated)
	local d=Definitions[item.DefinitionId]
	return rotated and d.Height or d.Width, rotated and d.Width or d.Height
end
local function copyPositions(positions)
	local result={}
	for id,p in pairs(positions) do result[id]=table.clone(p) end
	return result
end
local function fits(c,item,x,y,rotated,ignore,positions)
	if not item or type(rotated)~="boolean" or not integer(x) or not integer(y) then return false end
	local def=Definitions[item.DefinitionId]
	if not c.AllowBags and (def.ContainerType or def.Category=="Container") then return false end
	if c.HoldType and (def.HoldType~=c.HoldType or item.Quantity~=1) then return false end
	local w,h=dimensions(item,rotated)
	if c.PlateType and (def.PlateType~=c.PlateType or item.Quantity~=1 or w~=2 or h~=2 or rotated or y~=1 or (x~=1 and x~=3)) then return false end
	if x+w-1>c.Width or y+h-1>c.Height then return false end
	for id,p in pairs(positions or c.positions) do
		if id~=ignore then
			if c.HoldType then return false end
			local other=Items.Get(id)
			if not other then return false end
			local ow,oh=dimensions(other,p.Rotated)
			if x<p.X+ow and x+w>p.X and y<p.Y+oh and y+h>p.Y then return false end
		end
	end
	return true
end
function Service.Create(kind,owner)
	local d=Types[kind]
	if not d then return nil,"UnknownContainerType" end
	local id=HttpService:GenerateGUID(false)
	containers[id]={Id=id,Kind=kind,Owner=owner,Width=d.Width,Height=d.Height,AllowBags=d.AllowBags,HoldType=d.HoldType,PlateType=d.PlateType,positions={}}
	return id
end
function Service.GetLocation(id) return locations[id] end
function Service.GetPositions(id)
	local c=containers[id]
	return c and copyPositions(c.positions)
end
function Service.Fits(id,item,x,y,rotated,ignore,positions)
	local c=containers[id]
	return c~=nil and fits(c,item,x,y,rotated,ignore,positions)
end
function Service.FindFree(id,item,positions)
	local c=containers[id]
	if not c then return nil end
	for y=1,c.Height do for x=1,c.Width do
		if fits(c,item,x,y,false,nil,positions) then return {X=x,Y=y,Rotated=false} end
	end end
end
-- Replace a container's layout as a single non-yielding transaction.
-- Incoming items must not already belong to a different container.
function Service.Replace(id,positions)
	local c=containers[id]
	if not c or type(positions)~="table" then return false,"InvalidContainer" end
	for itemId,p in pairs(positions) do
		if type(p)~="table" or (locations[itemId] and locations[itemId]~=id) or not fits(c,Items.Get(itemId),p.X,p.Y,p.Rotated,itemId,positions) then
			return false,"InvalidPlacement"
		end
	end
	for itemId in pairs(c.positions) do locations[itemId]=nil end
	c.positions=copyPositions(positions)
	for itemId in pairs(c.positions) do locations[itemId]=id end
	return true
end
function Service.Transfer(source,dest,itemId,x,y,rotated)
	local a,b=containers[source],containers[dest]
	if not a or not b or locations[itemId]~=source or not a.positions[itemId] then return false,"NotOwned" end
	local item=Items.Get(itemId)
	if not fits(b,item,x,y,rotated,source==dest and itemId or nil) then return false,"NoSpace" end
	a.positions[itemId]=nil
	b.positions[itemId]={X=x,Y=y,Rotated=rotated}
	locations[itemId]=dest
	return true
end
-- Validate both layouts before touching either ownership index. No yields.
function Service.StoreSidearm(source,dest,id)
	local a,b=containers[source],containers[dest]
	if not a or not b or a==b or b.Kind~="PistolHolster" or locations[id]~=source then return false end
	local slot=a.positions[id]
	local item=Items.Get(id)
	if not slot or not fits(b,item,1,1,false,nil,{}) then return false end
	local old=next(b.positions)
	local replacement
	if old then
		if locations[old]~=dest or next(b.positions,old) then return false end
		local previous=Items.Get(old)
		local layout=copyPositions(a.positions)
		layout[id]=nil
		if fits(a,previous,slot.X,slot.Y,slot.Rotated,nil,layout) then
			replacement=slot
		else
			replacement=Service.FindFree(source,previous,layout)
		end
		if not replacement then return false end
	end
	a.positions[id]=nil
	if old then
		b.positions[old]=nil
		a.positions[old]=replacement
		locations[old]=source
	end
	b.positions[id]={X=1,Y=1,Rotated=false}
	locations[id]=dest
	return true,old
end
function Service.Snapshot(id)
	local c=containers[id]
	if not c then return nil end
	local list,weight={},0
	for itemId,p in pairs(c.positions) do
		local item=Items.Get(itemId)
		if item then
			local row=table.clone(item)
			row.X,row.Y,row.Rotated=p.X,p.Y,p.Rotated
			table.insert(list,row)
			weight+=Items.GetWeight(itemId)
		end
	end
	return {Id=id,Kind=c.Kind,Width=c.Width,Height=c.Height,Items=list,Weight=weight}
end
function Service.Destroy(id)
	local c=containers[id]
	if not c or next(c.positions) then return false end
	containers[id]=nil
	return true
end
return table.freeze(Service)
