-- Proving Grounds only. The deck and practice rigs exist for this test session.
return function(impact)
	if not game.RunService:IsStudio() or game.PlaceId~=133351465612805 then return end
	local origin=Vector3.new(-228,260,-510)
	local folder=Instance.new("Folder")
	folder.Name="SMBoxing"
	folder.Parent=workspace
	local function part(name,pos,size,col)
		local v=Instance.new("Part")
		v.Name=name v.Anchored=true v.Position=origin+pos v.Size=size v.Color=col
		v.Material=Enum.Material.SmoothPlastic v.Parent=folder
		return v
	end
	local dark=Color3.fromRGB(42,47,57)
	local line=Color3.fromRGB(188,173,142)
	part("Deck",Vector3.zero,Vector3.new(56,1,42),dark)
	for x=-24,24,12 do part("Lane",Vector3.new(x,.51,-6),Vector3.new(.09,.03,22),line) end
	part("Cover",Vector3.new(-12,3,1),Vector3.new(.6,5,6),line)
	local homes={}
	local remote=Instance.new("RemoteEvent")
	remote.Name="SMBoxingLab"
	local function dummy(source,x,label)
		local old=source.Archivable source.Archivable=true
		local char=source:Clone() source.Archivable=old
		char.Name=label
		if folder:FindFirstChild(label) then char:Destroy() return end
		for _,v in char:GetDescendants() do
			if v:IsA("Accessory") or v:IsA("LuaSourceContainer") or v:IsA("ForceField") or v.Name=="SMHeldItem" then v:Destroy() end
		end
		local h,r=char.Humanoid,char.HumanoidRootPart
		h.DisplayName=label h.Health=h.MaxHealth h.BreakJointsOnDeath=false h.AutoRotate=false
		h:SetAttribute("SMGuard",label=="Guard")
		local start=origin+Vector3.new(x,3.6,-6)
		char:PivotTo(CFrame.new(start)*CFrame.Angles(0,math.pi,0))
		char.Parent=folder
		h:SetAttribute("SMRagdolled",false)
		r:SetNetworkOwner(nil)
		char:AddTag("SMBoxer")
		h.Died:Once(function()
			require(script.Parent.RagdollService).Activate(h,math.huge)
			task.wait(3)
			char:Destroy()
			local player=game.Players:GetPlayers()[1]
			if player and player.Character then dummy(player.Character,x,label) end
		end)
		if label=="Footwork" then
			h.WalkSpeed=4
			local step=1
			while h.Health>0 and char.Parent do
				h:MoveTo(start+Vector3.xAxis*step*3)
				step=-step
				task.wait(1.6)
			end
		elseif label=="Spar" then
			while h.Health>0 and char.Parent do
				task.wait(1.55)
				for _,p in game.Players:GetPlayers() do
					local c=p.Character
					local t=c and c:FindFirstChild("HumanoidRootPart")
					if t and (t.Position-r.Position).Magnitude<3.8 and h.Health>0 and c.Humanoid.Health>0 then
						r.CFrame=CFrame.lookAt(r.Position,Vector3.new(t.Position.X,r.Position.Y,t.Position.Z))
						game.ReplicatedStorage.SMMelee:FireAllClients("Swing",char,1,workspace:GetServerTimeNow())
						task.wait(.18)
						if h.Health>0 and t.Parent and (t.Position-r.Position).Magnitude<3.85 then impact(char,r,c.Humanoid,1) end
						break
					end
				end
			end
		end
	end
	local built=false
	remote.OnServerEvent:Connect(function(p)
		local c=p.Character
		if not c or not c:FindFirstChild("HumanoidRootPart") then return end
		if homes[p] then c:PivotTo(homes[p]) homes[p]=nil return end
		homes[p]=c:GetPivot()
		if not built then
			built=true
			for i,name in {"Target","Guard","Footwork","Spar"} do task.spawn(dummy,c,-30+i*12,name) end
		end
		c:PivotTo(CFrame.new(origin+Vector3.new(-18,4,-2.7)))
	end)
	game.Players.PlayerRemoving:Connect(function(p) homes[p]=nil end)
	remote.Parent=game.ReplicatedStorage
end
