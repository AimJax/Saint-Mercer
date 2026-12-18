-- Client-only previews. Static items are pooled by definition and orientation.
local rs=game.ReplicatedStorage
local T=require(script.Parent.UITheme)
local View={}
local pool={}
local active={}
local function viewport(parent,name)
	local v=Instance.new("ViewportFrame")
	v.BackgroundTransparency=1 v.Name=name v.BorderSizePixel=0
	v.Ambient=Color3.fromRGB(190,176,200)
	v.LightColor=Color3.fromRGB(255,242,225)
	v.LightDirection=Vector3.new(-.8,-1,-.75)
	local cam=Instance.new("Camera")
	cam.FieldOfView=28 cam.Parent=v v.CurrentCamera=cam
	v.Parent=parent
	return v,cam
end
function View.release()
	for _,entry in active do
		entry.v.Parent=nil
		local q=pool[entry.key]
		if #q<4 then table.insert(q,entry.v) else entry.v:Destroy() end
	end
	table.clear(active)
end
local angles={pistol_9mm={0,-87,99},revolver_heavy={0,-87,99},test_rifle={0,-87,9},flashlight={0,-83,70},backpack={-14,32,0},armor_carrier={-9,22,0},pistol_holster={-12,-38,0},weapon_sling={0,30,0}}
for key in require(rs.WeaponDefinitions) do angles[key]={0,-87,90} end
function View.item(parent,id,rotated,w,h)
	local source=rs:FindFirstChild("SMItemViews")
	local template=source and source:FindFirstChild(id)
	if not template then return false end
	local key=id..":"..tostring(rotated)..":"..w..":"..h
	pool[key]=pool[key] or {}
	local v=table.remove(pool[key])
	if not v then
		local camera
		v,camera=viewport(parent,id)
		local m=template:Clone()
		local a=angles[id] or {-10,23,0}
		local rot=CFrame.Angles(0,0,math.rad(a[3]+(rotated and 90 or 0)))*CFrame.Angles(math.rad(a[1]),math.rad(a[2]),0)
		local pivot=m:GetBoundingBox()
		local min,max=Vector3.one*math.huge,-Vector3.one*math.huge
		for _,p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.CFrame=rot*CFrame.new(-pivot.Position)*p.CFrame
				for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
					local q=p.CFrame:PointToWorldSpace(p.Size*Vector3.new(x,y,z)*.5)
					min=min:Min(q) max=max:Max(q)
				end end end
			end
		end
		local size=max-min
		local distance=math.max(size.Y,size.X*h/w)*.53/math.tan(math.rad(14))+size.Z*.42
		camera.CFrame=CFrame.new((min+max)*.5+Vector3.zAxis*distance)
		m.Parent=v
	end
	v.Parent=parent v.Size=UDim2.fromOffset(w,h)
	v.Position=UDim2.fromOffset(4,3)
	table.insert(active,{v=v,key=key})
	return true
end

-- Build a static display rig. Animation transforms and live body CFrames are
-- deliberately excluded. Equipment welds retain their local mounting offsets.
local rad=math.rad
local relaxed={
	LeftShoulder=CFrame.Angles(rad(-3),0,rad(-4)),
	RightShoulder=CFrame.Angles(rad(-3),0,rad(4)),
	LeftElbow=CFrame.Angles(rad(9),0,0),
	RightElbow=CFrame.Angles(rad(9),0,0),
	LeftHip=CFrame.Angles(0,rad(5),rad(-2)),
	RightHip=CFrame.Angles(0,rad(-5),rad(2)),
	LeftAnkle=CFrame.Angles(0,0,rad(2)),
	RightAnkle=CFrame.Angles(0,0,rad(-2)),
}
local function stand(copy)
	local held=copy:FindFirstChild("SMHeldItem")
	if held then held:Destroy() end
	local graph={}
	local function link(a,b,offset)
		if not a or not b then return end
		graph[a]=graph[a] or {}
		graph[b]=graph[b] or {}
		graph[a][b]=offset
		graph[b][a]=offset:Inverse()
	end
	for _,o in copy:GetDescendants() do
		if o:IsA("BasePart") then
			o.Anchored=true o.LocalTransparencyModifier=0 o.CanCollide=false
		elseif o:IsA("Humanoid") then
			o.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
		elseif o:IsA("AnimationConstraint") or o:IsA("RigidConstraint") then
			local a,b=o.Attachment0,o.Attachment1
			if a and b then
				link(a.Parent,b.Parent,a.CFrame*(relaxed[o.Name] or CFrame.identity)*b.CFrame:Inverse())
			end
		elseif o:IsA("JointInstance") then
			link(o.Part0,o.Part1,o.C0*(relaxed[o.Name] or CFrame.identity)*o.C1:Inverse())
		elseif o:IsA("WeldConstraint") and o.Part0 and o.Part1 then
			link(o.Part0,o.Part1,o.Part0.CFrame:ToObjectSpace(o.Part1.CFrame))
		end
		if o:IsA("Constraint") or o:IsA("JointInstance") or o:IsA("WeldConstraint") or o:IsA("Animator")
			or o:IsA("LuaSourceContainer") or o:IsA("Sound") or o:IsA("BillboardGui") or o:IsA("ParticleEmitter")
			or o:IsA("Highlight") or o:IsA("Trail") or o:IsA("ForceField") then o:Destroy() end
	end
	local seen={}
	local function place(part,cf)
		if seen[part] or not part:IsDescendantOf(copy) then return end
		seen[part]=true
		part.CFrame=cf
		if graph[part] then
			for child,offset in graph[part] do
				if not seen[child] then place(child,cf*offset) end
			end
		end
	end
	place(copy.HumanoidRootPart,CFrame.Angles(0,math.pi,0))
	-- Omit transient effects or partially replicated parts with no mount.
	for _,o in copy:GetDescendants() do
		if o:IsA("BasePart") and not seen[o] then o:Destroy() end
	end
end

function View.avatar(parent,player)
	local v,cam=viewport(parent,"Character")
	v.Size=UDim2.fromScale(1,1)
	v.LightDirection=Vector3.new(-.4,-.65,-1)
	v.Ambient=Color3.fromRGB(166,155,181)
	local world=Instance.new("WorldModel",v)
	local yaw=0
	local model,connection,removed,pending
	local distance
	local function orbit()
		cam.CFrame=CFrame.Angles(0,-yaw,0)*CFrame.new(0,0,distance)
	end
	local function rebuild()
		local c=player.Character
		if not c or not c:FindFirstChild("HumanoidRootPart") then return end
		local start=os.clock()
		local old=c.Archivable c.Archivable=true
		local copy=c:Clone()
		c.Archivable=old
		if not copy then return end
		stand(copy)
		local cf,size=copy:GetBoundingBox()
		-- Keep the rotation axis through the torso, even with asymmetric gear.
		copy:PivotTo(CFrame.new(0,-cf.Position.Y,0)*copy:GetPivot())
		distance=math.max(size.Y,size.X*1.26)*.59/math.tan(rad(14))
		if model then model:Destroy() end
		model=copy orbit() copy.Parent=world
		v:SetAttribute("BuildMs",(os.clock()-start)*1000)
		v:SetAttribute("Builds",(v:GetAttribute("Builds") or 0)+1)
	end
	local function invalidate(o)
		if pending or o.Name=="SMHeldItem" then return end
		if not (o:IsA("Model") or o:IsA("Accessory") or o:IsA("Clothing") or o:IsA("BasePart") or o:IsA("BodyColors")) then return end
		pending=task.delay(.075,function()
			pending=nil
			if connection then rebuild() end
		end)
	end
	local function close()
		if pending then task.cancel(pending) pending=nil end
		if connection then connection:Disconnect() removed:Disconnect() connection=nil end
		if model then model:Destroy() model=nil end
	end
	return {
		open=function()
			close()
			yaw=0
			local c=player.Character
			if not c then return end
			connection=c.ChildAdded:Connect(invalidate)
			removed=c.ChildRemoved:Connect(invalidate)
			rebuild()
		end,
		close=close,
		angle=function() return yaw end,
		rotate=function(value)
			if value==yaw or not model then return end
			yaw=value
			orbit()
		end,
	}
end
return View
