local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Items = require(script.Parent:WaitForChild("ItemService"))
local Definitions = require(RS:WaitForChild("ItemDefinitions"))
local Database = require(RS:WaitForChild("ClothingDatabase"))
local Clothing = require(script.Parent:WaitForChild("ClothingService"))
local remote = Instance.new("RemoteFunction")
remote.Name = "SMInventory"
local inventories = {}
local drops = Instance.new("Folder")
drops.Name = "SMWorldItems"
drops.Parent = workspace
local W, H = 8, 6
local QA = RunService:IsStudio() or game.PlaceId == 133351465612805
local function integer(v) return type(v) == "number" and v >= 1 and v <= 120 and v % 1 == 0 end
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
	local equipped = {}
	for slot,id in pairs(inv.equipped) do
		equipped[slot] = Items.Get(id)
	end
	return {Width=W,Height=H,Items=list,Equipped=equipped,Weight=weight,Revision=inv.revision,Error=reason}
end
local function setup(player)
	if inventories[player] then return end
	local inv = {positions={},equipped={},revision=0,last=0,busy=false}
	inventories[player] = inv
	for slot,definition in pairs(Database.Slots) do
		local item=Items.Create(definition.Starter,1)
		if item then inv.equipped[slot]=item.Id end
	end
	if QA then
		for _, entry in ipairs({{"bandage",5},{"bandage",2},{"medkit",1},{"water_bottle",1},{"flashlight",1},{"test_pistol",1},{"test_magazine",1},{"test_ammunition",40},{"test_ammunition",20},{"backpack",1},{"alternate_bottom",1}}) do
			local item = Items.Create(entry[1],entry[2])
			local p = free(inv,item)
			if p then inv.positions[item.Id]=p else Items.Destroy(item.Id) end
		end
	end
end
Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(function(player)
	local inv = inventories[player]
	if inv then
		for id in pairs(inv.positions) do Items.Destroy(id) end
		for _,id in pairs(inv.equipped) do Items.Destroy(id) end
	end
	inventories[player]=nil
end)
for _, player in ipairs(Players:GetPlayers()) do setup(player) end
remote.OnServerInvoke = function(player, action, request)
	local inv = inventories[player]
	if not inv then return nil end
	if inv.busy then return snapshot(inv,"Equipment update in progress") end
	local now = os.clock()
	if now-inv.last < 0.12 then return snapshot(inv,"Slow down") end
	inv.last=now
	if action=="Get" then return snapshot(inv) end
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not h or h.Health<=0 or h:GetAttribute("SMRagdolled") then return snapshot(inv,"Unavailable") end
	if type(request)~="table" or request.Revision~=inv.revision then return snapshot(inv,"Invalid or stale request") end
	if action=="Equip" or action=="Unequip" then
		local slot=request.Slot
		if type(slot)~="string" or not Database.GetSlot(slot) then return snapshot(inv,"Invalid clothing slot") end
		local oldId=inv.equipped[slot]
		local oldItem=oldId and Items.Get(oldId)
		local newItem
		if action=="Equip" then
			if type(request.Id)~="string" or not inv.positions[request.Id] then return snapshot(inv,"Item not owned") end
			newItem=Items.Get(request.Id)
			if not newItem or Definitions[newItem.DefinitionId].ClothingSlot~=slot then return snapshot(inv,"Wrong clothing slot") end
		elseif not oldItem then return snapshot(inv,"Slot is empty") end
		-- Plan the entire exchange before changing appearance or ownership.
		local positions=table.clone(inv.positions)
		if newItem then positions[newItem.Id]=nil end
		if oldItem then
			local placement=free({positions=positions},oldItem)
			if not placement then return snapshot(inv,"No space for equipped clothing") end
			positions[oldId]=placement
		end
		inv.busy=true
		local called,applied=pcall(Clothing.ApplyItem,player,slot,newItem and newItem.DefinitionId or Database.GetSlot(slot).Fallback)
		inv.busy=false
		if not called or not applied or inventories[player]~=inv then return snapshot(inv,"Clothing change failed") end
		inv.positions=positions
		inv.equipped[slot]=newItem and newItem.Id or nil
		inv.revision+=1
		return snapshot(inv)
	end
	if type(request.Id)~="string" or not inv.positions[request.Id] then return snapshot(inv,"Invalid or stale request") end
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
	elseif action=="Drop" then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then return snapshot(inv,"Unavailable") end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {player.Character,drops}
		params.RespectCanCollide = true
		local ahead = root.Position + root.CFrame.LookVector * 3
		local floor = workspace:Raycast(ahead + Vector3.new(0,2,0),Vector3.new(0,-10,0),params)
		if not floor then return snapshot(inv,"No ground") end
		local part = Instance.new("Part")
		part.Name = Definitions[item.DefinitionId].Name
		part.Size = Vector3.new(0.8,0.35,0.8)
		part.Color = Color3.fromRGB(83,88,92)
		part.Anchored = true
		part.CanCollide = false
		part.Position = floor.Position + Vector3.new(0,0.18,0)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Pick up"
		prompt.ObjectText = part.Name .. " x" .. item.Quantity
		prompt.MaxActivationDistance = 7
		prompt.Parent = part
		local claimed = false
		inv.positions[id] = nil
		part.Destroying:Connect(function() if not claimed then Items.Destroy(id) end end)
		prompt.Triggered:Connect(function(taker)
			local dest = inventories[taker]
			local char = taker.Character
			local th = char and char:FindFirstChildOfClass("Humanoid")
			local tr = char and char:FindFirstChild("HumanoidRootPart")
			if claimed or not dest or dest.busy or not th or th.Health <= 0 or th:GetAttribute("SMRagdolled") or not tr or (tr.Position-part.Position).Magnitude > 8 then return end
			local current = Items.Get(id)
			if not current then return end
			local placement = free(dest,current)
			if not placement then return end
			claimed = true
			dest.positions[id] = placement
			dest.revision += 1
			part:Destroy()
		end)
		part.Parent = drops
		task.delay(300,function() if part.Parent then part:Destroy() end end)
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
