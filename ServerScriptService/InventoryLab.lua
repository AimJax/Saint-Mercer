-- Studio-only. Each fixture has its own real personal container and shortcut map.
local Containers=require(script.Parent.ContainerService)
local Items=require(script.Parent.ItemService)
local Bags=require(script.Parent.BackpackService)
local function stock(dest,key)
	local item=assert(Items.Create(key,1))
	local layout=Containers.GetPositions(dest)
	local free=Containers.FindFree(dest,item)
	if not free then Items.Destroy(item.Id) return end
	layout[item.Id]=free
	assert(Containers.Replace(dest,layout))
	return item.Id
end
return function(inventories,snapshot,holster)
	if not game.RunService:IsStudio() or game.PlaceId~=133351465612805 then return end
	local sessions={}
	local deck=Instance.new("Part")
	deck.Name="AfterHoursStudio"
	deck.Anchored=true
	deck.Size=Vector3.new(64,1,64)
	deck.Position=Vector3.new(-228,230,-510)
	deck.Color=Color3.fromRGB(105,92,123)
	deck.Parent=workspace
	local remote=Instance.new("RemoteFunction")
	remote.Name="SMInventoryLab"
	remote.OnServerInvoke=function(player,key)
		local inv=inventories[player]
		local char=player.Character
		local h=char and char:FindFirstChildOfClass("Humanoid")
		if not inv or inv.busy or inv.transfer or not h or h.Health<=0 or h:GetAttribute("SMRagdolled") then return end
		if os.clock()-(inv.labTime or -1)<.25 then return end
		inv.labTime=os.clock()
		local s=sessions[player]
		if not s then
			if key~="Enter" then return end
			s={Normal={inv.container,inv.hotbar}}
			sessions[player]=s
		end
		if key=="Enter" then
			s.home=char:GetPivot()
			char:PivotTo(CFrame.new(deck.Position+Vector3.new(0,4,4)))
			return true
		end
		if not s.home then return end
		if key=="Wear" then
			local id=inv.equipped.Armor
			if not id then return "Equip carrier first" end
			local plate=next(Containers.GetPositions(Bags.Get(id)))
			if not plate then return "Install plate first" end
			Items.SetCondition(plate,45)
		else
			local mode=key=="Exit" and "Normal" or key
			if mode~="Normal" and mode~="Empty" and mode~="Full" and mode~="Sample" then return end
			if not s[mode] then
				local dest=assert(Containers.Create("Personal",player.UserId))
				s[mode]={dest,{}}
				if mode=="Full" then
					while stock(dest,"bandage") do end
				elseif mode=="Sample" then
					local bag=stock(dest,"backpack")
					stock(Bags.Get(bag),"water_bottle")
					for _,id in {"alternate_bottom","armor_plate","armor_plate","medkit","bandage","flashlight"} do stock(dest,id) end
				end
			end
			holster(inv)
			inv.inspect=nil inv.ready=nil
			inv.container,inv.hotbar=table.unpack(s[mode])
			if key=="Exit" then char:PivotTo(s.home) s.home=nil end
		end
		inv.revision+=1
		snapshot(inv)
		return true
	end
	remote.Parent=game.ReplicatedStorage
	game.Players.PlayerRemoving:Connect(function(p)
		for k,v in sessions[p] or {} do
			if k~="home" and (not inventories[p] or inventories[p].container~=v[1]) then
				local layout=Containers.GetPositions(v[1])
				if layout then
					Containers.Replace(v[1],{})
					Containers.Destroy(v[1])
					for id in layout do Bags.DestroyItem(id) end
				end
			end
		end
		sessions[p]=nil
	end)
end
