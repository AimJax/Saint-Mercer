-- Geometry shared by local pose presentation, server queries and Studio diagnostics.
local G={}
local names=string.split("LowerTorso UpperTorso Head LeftUpperArm LeftLowerArm LeftHand RightUpperArm RightLowerArm RightHand LeftUpperLeg LeftLowerLeg LeftFoot RightUpperLeg RightLowerLeg RightFoot"," ")
local parents={0,1,2,2,4,5,2,7,8,1,10,11,1,13,14}
G.names=names
G.body={Torso=true,["Left Arm"]=true,["Right Arm"]=true,["Left Leg"]=true,["Right Leg"]=true}
for _,name in names do G.body[name]=true end

function G.frames(root,joints,pose)
	local out={[0]=root}
	for i=1,15 do
		local j=joints[i]
		local parent=out[parents[i]]
		if j and j.Parent and parent then
			local offset=pose[i] or j.Transform
			if j:IsA("Motor6D") then
				out[i]=parent*j.C0*offset*j.C1:Inverse()
			elseif j.Attachment0 and j.Attachment1 then
				out[i]=parent*j.Attachment0.CFrame*offset*j.Attachment1.CFrame:Inverse()
			end
		end
	end
	return out
end

function G.turn(from,to)
	local axis=from:Cross(to)
	if axis.Magnitude<1e-5 then return CFrame.identity end
	return CFrame.fromAxisAngle(axis.Unit,math.min(math.rad(82),from:Angle(to)))
end

function G.align(pivot,tip,point)
	local d=point-pivot
	if d.Magnitude<.2 then return CFrame.identity end
	local rot=CFrame.identity
	for _=1,3 do
		local v=d-rot:VectorToWorldSpace(tip.Position-pivot)
		if v.Magnitude<.1 or v:Dot(d)<=0 then break end
		rot=G.turn(tip.LookVector,v.Unit)
	end
	return rot
end

-- Slab intersection in body-part space. Direction must have unit length.
function G.box(origin,unit,cf,size,limit)
	local o=cf:PointToObjectSpace(origin)
	local d=cf:VectorToObjectSpace(unit)
	local half=size*.5
	local near,far=0,limit
	for _,axis in {"X","Y","Z"} do
		local v,p,h=d[axis],o[axis],half[axis]
		if math.abs(v)<1e-6 then
			if math.abs(p)>h then return end
		else
			local a,b=(-h-p)/v,(h-p)/v
			near=math.max(near,math.min(a,b))
			far=math.min(far,math.max(a,b))
			if near>far then return end
		end
	end
	return near
end

-- Ignore dress meshes and invisible roots, never skip a world obstruction.
function G.cast(origin,delta,exclude)
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	for _=1,18 do
		params.FilterDescendantsInstances=exclude
		local hit=workspace:Raycast(origin,delta,params)
		if not hit then return end
		local part=hit.Instance
		local node=part.Parent
		while node and node~=workspace and not (node:IsA("Model") and node:FindFirstChildOfClass("Humanoid")) do node=node.Parent end
		if not node or node==workspace or (part.Parent==node and G.body[part.Name]) then return hit end
		table.insert(exclude,part:FindFirstAncestorOfClass("Accessory") or part)
	end
	return workspace:Raycast(origin,delta,params)
end
return G
