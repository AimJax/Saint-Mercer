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

function View.avatar(parent,player)
	local v,cam=viewport(parent,"Character")
	v.Size=UDim2.fromScale(1,1)
	v.LightDirection=Vector3.new(-.4,-.65,-1)
	v.Ambient=Color3.fromRGB(166,155,181)
	local world=Instance.new("WorldModel",v)
	local yaw=math.rad(-13)
	local model,origin,connection,removed,dirty
	local function pose()
		if model then model:PivotTo(CFrame.Angles(0,yaw,0)*origin) end
	end
	local function rebuild()
		local c=player.Character
		if not c or not c:FindFirstChild("HumanoidRootPart") then return end
		local start=os.clock()
		local old=c.Archivable c.Archivable=true
		local copy=c:Clone()
		c.Archivable=old
		if not copy then return end
		for _,o in copy:GetDescendants() do
			if o:IsA("LuaSourceContainer") or o:IsA("Sound") or o:IsA("BillboardGui") or o:IsA("ParticleEmitter") or o:IsA("Highlight") or o:IsA("Trail") or o:IsA("ForceField") then o:Destroy()
			elseif o:IsA("BasePart") then o.Anchored=true o.LocalTransparencyModifier=0 o.CanCollide=false
			elseif o:IsA("Humanoid") then o.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None end
		end
		local root=copy.HumanoidRootPart
		copy:PivotTo(CFrame.Angles(0,math.pi,0)*root.CFrame:ToObjectSpace(copy:GetPivot()))
		local cf,size=copy:GetBoundingBox()
		origin=CFrame.new(-cf.Position)*copy:GetPivot()
		cam.CFrame=CFrame.new(0,0,math.max(size.Y,size.X*1.26)*.59/math.tan(math.rad(14)))
		if model then model:Destroy() end
		model=copy pose() copy.Parent=world
		dirty=false
		v:SetAttribute("BuildMs",(os.clock()-start)*1000)
		v:SetAttribute("Builds",(v:GetAttribute("Builds") or 0)+1)
	end
	local queued=false
	local function invalidate(o)
		if o and not (o:IsA("Model") or o:IsA("Accessory") or o:IsA("Clothing") or o:IsA("BasePart") or o:IsA("BodyColors")) then return end
		dirty=true
		if queued then return end
		queued=true
		task.delay(.075,function()
			queued=false
			if connection and dirty then rebuild() end
		end)
	end
	local function close()
		if connection then connection:Disconnect() removed:Disconnect() connection=nil end
		if model then model:Destroy() model=nil end
	end
	return {
		open=function()
			close()
			local c=player.Character
			if not c then return end
			connection=c.ChildAdded:Connect(invalidate)
			removed=c.ChildRemoved:Connect(invalidate)
			rebuild()
		end,
		close=close,
		rotate=function(dx) yaw+=dx*.012 pose() end,
		refresh=invalidate,
	}
end
return View
