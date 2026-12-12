local RS=game:GetService("ReplicatedStorage")
local Containers=require(script.Parent:WaitForChild("ContainerService"))
local Items=require(script.Parent:WaitForChild("ItemService"))
local Definitions=require(RS:WaitForChild("ItemDefinitions"))
local Service={}
local storage={}
function Service.Get(id)
	local item=Items.Get(id)
	local d=item and Definitions[item.DefinitionId]
	if not d or not d.ContainerType then return nil end
	if not storage[id] then storage[id]=assert(Containers.Create(d.ContainerType,id)) end
	return storage[id]
end
function Service.DestroyItem(id)
	local container=storage[id]
	if container then
		local positions=Containers.GetPositions(container)
		Containers.Replace(container,{})
		Containers.Destroy(container)
		storage[id]=nil
		for child in pairs(positions) do Items.Destroy(child) end
	end
	Items.Destroy(id)
end
function Service.Attach(character,id)
	if not character then return end
	local previous=character:FindFirstChild("SMBackpack")
	if previous then previous:Destroy() end
	if not id then return end
	local torso=character:FindFirstChild("UpperTorso")
	if not torso then return end
	local model=Instance.new("Model")
	model.Name="SMBackpack"
	local function piece(name,size,offset,color)
		local p=Instance.new("Part")
		p.Name=name;p.Size=size;p.Color=color;p.Material=Enum.Material.Fabric
		p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Massless=true
		p.CFrame=torso.CFrame*CFrame.new(offset)
		p.Parent=model
		local weld=Instance.new("WeldConstraint")
		weld.Part0=torso;weld.Part1=p;weld.Parent=p
	end
	local w,h,z=torso.Size.X,torso.Size.Y,torso.Size.Z
	local olive=Color3.fromRGB(67,77,55)
	local dark=Color3.fromRGB(39,45,36)
	piece("Main",Vector3.new(w*.83,h*1.05,.65),Vector3.new(0,0,z/2+.34),olive)
	piece("Pocket",Vector3.new(w*.66,h*.48,.22),Vector3.new(0,-h*.18,z/2+.74),dark)
	for _,side in ipairs({-1,1}) do
		piece("FrontStrap",Vector3.new(.16,h*.95,.08),Vector3.new(side*w*.30,0,-z/2-.045),dark)
		piece("ShoulderStrap",Vector3.new(.16,.10,z+.68),Vector3.new(side*w*.30,h/2+.025,.30),dark)
	end
	model.Parent=character
end
function Service.MakeDrop(root,torsoSize)
	local w,h,z=torsoSize.X,torsoSize.Y,torsoSize.Z
	root.Size=Vector3.new(w*.83,h*1.05,.65)
	root.Color=Color3.fromRGB(67,77,55)
	root.Material=Enum.Material.Fabric
	local function piece(name,size,offset,color)
		local p=Instance.new("Part")
		p.Name=name;p.Size=size;p.Color=color;p.Material=Enum.Material.Fabric
		p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
		p.CFrame=root.CFrame*CFrame.new(offset)
		p.Parent=root
	end
	local dark=Color3.fromRGB(39,45,36)
	piece("Pocket",Vector3.new(w*.66,h*.48,.22),Vector3.new(0,-h*.18,.40),dark)
	for _,side in ipairs({-1,1}) do
		piece("Strap",Vector3.new(.16,h*.95,.12),Vector3.new(side*w*.30,0,-.38),dark)
	end
	piece("Handle",Vector3.new(w*.30,.12,.16),Vector3.new(0,h*.55,0),dark)
end
return Service
