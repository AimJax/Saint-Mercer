-- Isolated, temporary Studio-only QA deck. No live remotes or world edits.
local Run=game:GetService("RunService")
if not Run:IsStudio() or game.PlaceId~=133351465612805 then return end
local RS=game.ReplicatedStorage
local G=require(RS.CombatGeometry)
local sampler=require(RS.MotionSampler)
local data=require(RS.MotionData)
local events=Instance.new("RemoteEvent")
events.Name="MercerLab"
events.Parent=RS
local base=Vector3.new(-228,180,-510)
local origin=CFrame.new(base+Vector3.new(0,3,0))
local deck,wall,target,home,pose
local members={}
local speed,distance,stance=0,30,1
local distances={12,30,65,110}
local speeds={0,4,8,14}
local index,rate=2,1
local function block(name,size,position)
	local part=Instance.new("Part")
	part.Name=name
	part.Size=size
	part.Position=position
	part.Anchored=true
	part.Material=Enum.Material.Concrete
	part.Color=Color3.fromRGB(67,76,80)
	part.Parent=deck
	return part
end
local function placeTarget()
	if not target then return end
	home=CFrame.new(base+Vector3.new(0,3,-distance))*CFrame.Angles(0,math.pi,0)
	local frames=G.frames(home,pose.joints,pose.values)
	for part,i in pose.parts do
		if part.Parent then part.CFrame=frames[i] or home end
	end
	target.HumanoidRootPart.CFrame=home
end
local function spawnTarget(char)
	if target then target:Destroy() end
	local original=char.Archivable
	char.Archivable=true
	target=char:Clone()
	char.Archivable=original
	target.Name="LabTarget"
	local root=target.HumanoidRootPart
	for _,v in target:GetChildren() do
		if v~=root and not v:IsA("Humanoid") and not (v:IsA("BasePart") and G.body[v.Name]) and not v:IsA("Clothing") and not v:IsA("BodyColors") then v:Destroy() end
	end
	local h=target.Humanoid
	h.BreakJointsOnDeath=false
	h.RequiresNeck=false
	h.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
	h.Health=h.MaxHealth
	pose={parts={},joints=sampler.rig(target),values={}}
	for _,v in target:GetDescendants() do
		if v:IsA("LuaSourceContainer") or v:IsA("Animator") then v:Destroy()
		elseif v:IsA("BasePart") then
			v.Anchored=true v.CanCollide=false v.CanQuery=v~=root
			pose.parts[v]=table.find(G.names,v.Name) or 0
		elseif v:IsA("Constraint") or v:IsA("Motor6D") then v.Enabled=false end
	end
	for i=1,15 do pose.values[i]=CFrame.identity end
	if stance>1 then sampler.sample(sampler.decode(data[stance==2 and "CrouchWalk" or "ProneIdle"]),.12,pose.values) end
	target.PrimaryPart=root
	target.Parent=deck
	placeTarget()
end
local function close(p)
	local old=members[p]
	members[p]=nil
	if p.Parent and p.Character and old then p.Character:PivotTo(old) end
	if not next(members) and deck then deck:Destroy() deck,wall,target,pose=nil,nil,nil,nil end
end
game.Players.PlayerRemoving:Connect(close)
events.OnServerEvent:Connect(function(p,action)
	local c=p.Character
	if not c or not c:FindFirstChild("UpperTorso") then return end
	if action=="Toggle" then
		if members[p] then close(p) events:FireClient(p,false) return end
		members[p]=c:GetPivot()
		if not deck then
			deck=Instance.new("Folder") deck.Name="MercerTestDeck" deck.Parent=workspace
			block("Deck",Vector3.new(60,1,150),base+Vector3.new(0,-.5,-60))
			for _,d in distances do
				local stripe=block("Distance",Vector3.new(52,.025,.13),base-Vector3.new(0,0,d))
				stripe.Color=Color3.fromRGB(190,168,108)
				stripe.CanCollide=false stripe.CanQuery=false
			end
			block("Backstop",Vector3.new(60,18,1),base+Vector3.new(0,9,-124))
			spawnTarget(c)
		end
		local count=0 for _ in members do count+=1 end
		c:PivotTo(origin+Vector3.new((count-1)*6,0,0))
	elseif not members[p] then return
	elseif action=="Move" then rate=rate%#speeds+1 speed=speeds[rate]
	elseif action=="Range" then index=index%#distances+1 distance=distances[index] placeTarget()
	elseif action=="Pose" then stance=stance%3+1 spawnTarget(c)
	elseif action=="Reset" then spawnTarget(c)
	elseif action=="Clear" then if target then target:Destroy() target=nil end
	elseif action=="Cover" then
		if wall then wall:Destroy() wall=nil else wall=block("Cover",Vector3.new(4,7,.6),base+Vector3.new(0,3.5,-5)) end
	else return end
	for viewer in members do events:FireClient(viewer,true,distance,speed,stance,wall~=nil) end
end)
local acc=0
Run.Heartbeat:Connect(function(dt)
	if not target or speed==0 then return end
	acc+=dt
	if acc<1/30 then return end
	acc=0
	local x=math.abs(workspace:GetServerTimeNow()*speed%32-16)-8
	target:PivotTo(home+Vector3.new(x,0,0))
end)
