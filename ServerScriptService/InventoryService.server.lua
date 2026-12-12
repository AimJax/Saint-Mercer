local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Items = require(script.Parent:WaitForChild("ItemService"))
local Definitions = require(RS:WaitForChild("ItemDefinitions"))
local remote = Instance.new("RemoteFunction")
remote.Name = "SMInventory"
local inventories = {}
local W, H = 8, 6
local QA = RunService:IsStudio() or game.PlaceId == 133351465612805
local function integer(v) return type(v) == "number" and v >= 1 and v <= 100 and v % 1 == 0 end
local function dimensions(item, rotated)
	local d = Definitions[item.DefinitionId]
	return rotated and d.Height or d.Width, rotated and d.Width or d.Height
end
local function fits(inv, item, x, y, rotated, ignore)
	local w, h = dimensions(item, rotated)
	if not integer(x) or not integer(y) or x+w-1 > W or y+h-1 > H then return false end
	for id, p in pairs(inv.positions) do
		if id ~= ignore then
			local other = Items.Get(id)
			local ow, oh = dimensions(other, p.Rotated)
			if x < p.X+ow and x+w > p.X and y < p.Y+oh and y+h > p.Y then return false end
		end
	end
	return true
end
local function free(inv, item)
	for y=1,H do for x=1,W do
		if fits(inv,item,x,y,false) then return {X=x,Y=y,Rotated=false} end
	end end
end
local function snapshot(inv, reason)
	local list, weight = {}, 0
	for id,p in pairs(inv.positions) do
		local item = Items.Get(id)
		if item then
			local row = table.clone(item)
			row.X, row.Y, row.Rotated = p.X,p.Y,p.Rotated
			table.insert(list,row)
			weight += Items.GetWeight(id)
		end
	end
	return {Width=W,Height=H,Items=list,Weight=weight,Revision=inv.revision,Error=reason}
end
local function setup(player)
	if inventories[player] then return end
	local inv = {positions={},revision=0,last=0}
	inventories[player] = inv
	if QA then
		for _, entry in ipairs({{"bandage",5},{"bandage",2},{"medkit",1},{"water_bottle",1},{"flashlight",1},{"test_pistol",1},{"test_magazine",1},{"test_ammunition",40},{"backpack",1}}) do
			local item = Items.Create(entry[1],entry[2])
			local p = free(inv,item)
			if p then inv.positions[item.Id]=p else Items.Destroy(item.Id) end
		end
	end
end
Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(function(player)
	local inv = inventories[player]
	if inv then for id in pairs(inv.positions) do Items.Destroy(id) end end
	inventories[player]=nil
end)
for _, player in ipairs(Players:GetPlayers()) do setup(player) end
remote.OnServerInvoke = function(player, action, request)
	local inv = inventories[player]
	if not inv then return nil end
	local now = os.clock()
	if now-inv.last < 0.12 then return snapshot(inv,"Slow down") end
	inv.last=now
	if action=="Get" then return snapshot(inv) end
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not h or h.Health<=0 or h:GetAttribute("SMRagdolled") then return snapshot(inv,"Unavailable") end
	if type(request)~="table" or request.Revision~=inv.revision or type(request.Id)~="string" or not inv.positions[request.Id] then return snapshot(inv,"Invalid or stale request") end
	local id=request.Id
	local item=Items.Get(id)
	if not item then return snapshot(inv,"Missing item") end
	if action=="Move" then
		if type(request.Rotated)~="boolean" or not fits(inv,item,request.X,request.Y,request.Rotated,id) then return snapshot(inv,"No space") end
		inv.positions[id]={X=request.X,Y=request.Y,Rotated=request.Rotated}
	elseif action=="Split" then
		if not integer(request.Quantity) or request.Quantity>=item.Quantity then return snapshot(inv,"Invalid quantity") end
		local p=free(inv,item)
		if not p then return snapshot(inv,"No free space") end
		local child=Items.Split(id,request.Quantity)
		if not child then return snapshot(inv,"Cannot split") end
		inv.positions[child.Id]=p
	elseif action=="Merge" then
		if type(request.Target)~="string" or not inv.positions[request.Target] then return snapshot(inv,"Invalid target") end
		local target,remaining=Items.Merge(request.Target,id)
		if not target then return snapshot(inv,"Cannot merge") end
		if not remaining then inv.positions[id]=nil end
	else return snapshot(inv,"Unknown action") end
	inv.revision+=1
	return snapshot(inv)
end
remote.Parent=RS
