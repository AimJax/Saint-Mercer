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

-- Presentation only. A screen hit at or behind the hands cannot be
-- reached by rotating the shoulders. Keep the camera direction immediate
-- and bound only the lateral convergence term, in camera space.
function G.presentation(pivot,tip,point,sample,root,state)
	local view=sample.camera
	local fresh=state.sample~=sample
	local dt=fresh and sample.dt or 0
	state.sample=sample
	local forward=view.LookVector
	local offset=point-pivot
	local depth=offset:Dot(forward)
	local lateral=offset-forward*depth
	local span=tip.Position-pivot
	local radius=math.max(1,span.Magnitude)
	local safe=math.max(depth,4*radius,15)
	local projected=view:VectorToObjectSpace(lateral)/safe
	-- At depth edges, a single pixel can alternate between wall and sky.
	-- Cap the parallax change independently of the player's yaw and pitch.
	local prev=state.parallax
	if prev then
		local diff=projected-prev
		local maxStep=math.min(.027,math.max(0,dt)*1.35)
		if diff.Magnitude>maxStep then projected=prev+diff.Unit*maxStep end
	end
	state.parallax=projected
	local goal=(forward+view:VectorToWorldSpace(projected)).Unit
	local localGoal=root:VectorToObjectSpace(goal)
	local yaw=math.atan2(-localGoal.X,-localGoal.Z)
	local pitch=math.asin(math.clamp(localGoal.Y,-1,1))
	-- Joint transforms are displayed after simulation. Horizontal root
	-- rotation already follows render input. Compensate only continuous
	-- vertical camera travel, never parallax, recoil or a single-frame jump.
	local tilt=math.asin(math.clamp(forward.Y,-1,1))
	if fresh then
		local delta=tilt-(state.tilt or tilt)
		local prior=state.delta or 0
		state.tilt,state.delta,state.lead=tilt,delta,0
		if prior*delta>0 and dt>0 and dt<.09 and math.abs(delta)<.105 then
			state.lead=math.sign(delta)*math.min(math.abs(delta),math.abs(prior),dt*1.5,.055)
		end
	end
	if not state.kicking then pitch+=state.lead or 0 end
	-- A half-turn has two valid arcs. Keep the chosen side until the
	-- root catches up, and limit only anatomically impossible snaps.
	if state.yaw and math.abs(yaw)>math.pi*.75 and state.yaw*yaw<0 then yaw=-yaw end
	yaw=math.clamp(yaw,-.85,.85)
	if state.yaw then
		local limit=math.min(.28,math.max(0,dt)*10)
		yaw=state.yaw+math.clamp(yaw-state.yaw,-limit,limit)
	end
	state.yaw=yaw
	goal=(root*CFrame.Angles(0,yaw,0)*CFrame.Angles(math.clamp(pitch,-1.32,1.15),0,0)).LookVector
	-- Solve the rotated tip offset analytically instead of iterating
	-- around a vanishing vector at contact.
	local axis=tip.LookVector
	local side=span-axis*span:Dot(axis)
	local distance=safe*math.sqrt(1+projected:Dot(projected))
	local ray=side+axis*math.sqrt(math.max(.01,distance*distance-side:Dot(side)))
	return G.turn(ray.Unit,goal)
end

function G.crouchWaist(root)
	-- Counter the authored pelvic height in parent space, preserving foot tracks.
	local lift=math.clamp(-.53-root.Y,-.235,.235)
	return root.Rotation:Inverse()*CFrame.new(0,lift,0)*CFrame.Angles(math.rad(-17),0,0)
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
