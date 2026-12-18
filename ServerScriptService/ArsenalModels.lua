-- Build one immutable mesh per design at startup. No yielding during item transfers.
local assets=game:GetService("AssetService")
local encoding=game:GetService("EncodingService")
local geometry=require(script.Parent.ArsenalGeometry)
local profiles=require(game.ReplicatedStorage.WeaponDefinitions)
local templates={}
local function build(source)
	local b=encoding:Base64Decode(buffer.fromstring(source.Data))
	local i=0
	local mesh=assert(assets:CreateEditableMesh())
	local colors={}
	local lo,hi=Vector3.one*1e5,-Vector3.one*1e5
	while i<buffer.len(b) do
		local rgb=Color3.fromRGB(buffer.readu8(b,i),buffer.readu8(b,i+1),buffer.readu8(b,i+2))
		local color=colors[rgb] or mesh:AddColor(rgb,1)
		colors[rgb]=color
		local nv,nf=buffer.readu16(b,i+3),buffer.readu16(b,i+5)
		i+=7
		local ids={}
		for j=0,nv-1 do
			local v=Vector3.new(buffer.readi16(b,i),buffer.readi16(b,i+2),buffer.readi16(b,i+4))/8000
			lo,hi=lo:Min(v),hi:Max(v)
			ids[j]=mesh:AddVertex(v)
			i+=6
		end
		for _=1,nf do
			local face=mesh:AddTriangle(ids[buffer.readu8(b,i)],ids[buffer.readu8(b,i+1)],ids[buffer.readu8(b,i+2)])
			mesh:SetFaceColors(face,{color,color,color})
			local normal=mesh:AddNormal()
			mesh:SetFaceNormals(face,{normal,normal,normal})
			i+=3
		end
	end
	local center=(lo+hi)*.5
	for _,v in mesh:GetVertices() do mesh:SetPosition(v,mesh:GetPosition(v)-center) end
	local result,content=assets:CreateDataModelContentAsync(Content.fromObject(mesh))
	mesh:Destroy()
	assert(result==Enum.CreateContentResult.Success,tostring(result))
	local p=assets:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Box})
	p.Name="Body"
	p.Color=Color3.new(1,1,1)
	p.Material=Enum.Material.SmoothPlastic
	p:SetAttribute("Center",center)
	for name,pos in {Muzzle=source.Tip,Eject=Vector3.new(.17,source.Tip.Y-.05,source.Tip.Z*.3)} do
		local a=Instance.new("Attachment")
		a.Name=name
		a.Position=pos-center
		a.Parent=p
	end
	p.Massless=true
	p.CanCollide=false
	p.CanTouch=false
	p.CanQuery=false
	return p
end
-- Preserve the source silhouettes on servers without dynamic mesh permission.
-- Use the major exterior components only, excluding fine inlays and bevels.
local function simplified(model,anchor,source,mount)
	local b=encoding:Base64Decode(buffer.fromstring(source.Data))
	local i,count=0,0
	while i<buffer.len(b) and count<16 do
		local color=Color3.fromRGB(buffer.readu8(b,i),buffer.readu8(b,i+1),buffer.readu8(b,i+2))
		local nv,nf=buffer.readu16(b,i+3),buffer.readu16(b,i+5)
		i+=7
		local lo,hi=Vector3.one*1e5,-Vector3.one*1e5
		for _=1,nv do
			local v=Vector3.new(buffer.readi16(b,i),buffer.readi16(b,i+2),buffer.readi16(b,i+4))/8000
			lo,hi=lo:Min(v),hi:Max(v)
			i+=6
		end
		i+=nf*3
		local size=hi-lo
		if size.X*size.Y*size.Z<.0008 then continue end
		count+=1
		local p=Instance.new("Part")
		p.Name="Exterior"..count
		p.Size=size
		p.Color=color
		p.Massless=true
		p.CanCollide=false
		p.CanTouch=false
		p.CanQuery=false
		local center=(lo+hi)*.5
		p.CFrame=anchor.CFrame*mount*CFrame.new(center)
		p.Parent=model
		local weld=Instance.new("WeldConstraint")
		weld.Part0=anchor
		weld.Part1=p
		weld.Parent=p
		if count==1 then
			model.PrimaryPart=p
			for name,pos in {Muzzle=source.Tip,Eject=Vector3.new(.17,source.Tip.Y-.05,source.Tip.Z*.3)} do
				local a=Instance.new("Attachment")
				a.Name=name
				a.Position=pos-center
				a.Parent=p
			end
		end
	end
	return count>0
end
for id,profile in profiles do
	local success,part=pcall(build,geometry[profile.Asset])
	if success then templates[id]=part else
		warn("Arsenal mesh",id,part)
		if tostring(part):find("not accessible") then break end
	end
end
return function(model,anchor,id,offset)
	local template=templates[id]
	if not profiles[id] then return false end
	local source=geometry[profiles[id].Asset]
	local a=source.Angles*math.pi/180
	-- Recenter the original fit-study offset on the current blocky R15 palm.
	local grip=source.Grip
	if profiles[id].HoldType=="Rifle" then
		grip=Vector3.new(-.31,grip.Y*.45,grip.Z)
	end
	local mount=offset or CFrame.new(grip)*CFrame.Angles(a.X,a.Y,a.Z)
	if not template then return simplified(model,anchor,source,mount) end
	local p=template:Clone()
	p.CFrame=anchor.CFrame*mount*CFrame.new(p:GetAttribute("Center"))
	p.Parent=model
	model.PrimaryPart=p
	local weld=Instance.new("WeldConstraint")
	weld.Part0=anchor
	weld.Part1=p
	weld.Parent=p
	return true
end
