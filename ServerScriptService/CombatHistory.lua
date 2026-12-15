-- Short server-only history. Replicated Animator handles ordinary movement.
-- Reconstruct local-only posture layers without creating physical colliders.
local RS=game.ReplicatedStorage
local Players=game.Players
local G=require(RS.CombatGeometry)
local sampler=require(RS.MotionSampler)
local data=require(RS.MotionData)
local rules=require(RS.MotionRules)
local core=require(RS.HandlingProfiles).Pistol.Core
local clips,records={},{}
local H={}
local function sample(out,key,t,loop)
	if not data[key] then return end
	local c=clips[key]
	if not c then c=sampler.decode(data[key]) clips[key]=c end
	if loop or t<c.length then sampler.sample(c,loop and t%c.length or t,out) end
end
local function capture(p,now)
	local c=p.Character
	local root=c and c:FindFirstChild("HumanoidRootPart")
	local h=c and c:FindFirstChildOfClass("Humanoid")
	if not root or not h or h.Health<=0 then records[p]=nil return end
	local rec=records[p]
	if not rec or rec.char~=c or (rec.joints[1] and not rec.joints[1].Parent) or (not rec.joints[1] and c:FindFirstChild("UpperTorso")) then
		rec={char=c,joints=sampler.rig(c),parts={},history={},last=now,phase=0}
		for _,part in c:GetChildren() do
			if part:IsA("BasePart") and G.body[part.Name] then rec.parts[part]=table.find(G.names,part.Name) or 0 end
		end
		records[p]=rec
	end
	local prone=h:GetAttribute("SMProne")
	local crouch=h:GetAttribute("SMCrouched")
	local stance=prone and "Prone" or crouch and "Crouch" or "Stand"
	local rag=h:GetAttribute("SMRagdolled")
	local v=root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
	local flat=Vector3.new(v.X,0,v.Z)
	local speed=flat.Magnitude
	local pose={}
	local aim=p:GetAttribute("SMWeaponState")=="Aiming" and not p:GetAttribute("SMReloadEnd")
	local dt=math.clamp(now-rec.last,0,.12)
	rec.last=now
	if rec.stance~=stance then
		local from=h:GetAttribute("SMFromPose")
		rec.change=from and from~="" and rules.change(from,stance) or nil
		rec.start=h:GetAttribute("SMPoseAt") or now
		rec.stance=stance
	end
	if speed>.4 then rec.change=nil end
	if not rag and rec.joints[1] then
		if prone then
			rec.phase=(rec.phase+speed*dt/2.8)%1
			sample(pose,"ProneIdle",now,true)
			if speed>.07 then sample(pose,rules.travel("Prone",aim,v.X,v.Z,speed),rec.phase*1.12,true) end
		elseif crouch and speed>1 then
			rec.phase=(rec.phase+speed*dt/4.188)%1
			sample(pose,v.Z>speed*.35 and "CrouchBackward" or "CrouchWalk",rec.phase*.698,true)
		end
		if rec.change then sample(pose,rec.change,now-rec.start,false) end
		if crouch and not prone and aim then
			local base=pose[1] or rec.joints[1].Transform
			pose[2]=base.Rotation:Inverse()*CFrame.new(0,math.clamp((-.53-base.Y)*.72,-.085,.085),0)*CFrame.Angles(math.rad(-17),0,0)
			pose[3]=CFrame.Angles(math.rad(17),0,0)
		end
		if p:GetAttribute("SMHeldKind")=="Pistol" and not p:GetAttribute("SMWeaponTransition") then
			sample(pose,(prone and "Prone" or "")..core..(aim and "Aim" or "LowReady")..(crouch and not prone and "Crouch" or ""),now,true)
		end
	end
	local f=not rag and G.frames(root.CFrame,rec.joints,pose) or {}
	local pivot=f[2] and f[2].Position or root.Position
	if aim and f[9] then
		local turn=G.turn(f[9]:VectorToWorldSpace(-Vector3.yAxis),(root.CFrame*CFrame.Angles(p:GetAttribute("SMAimPitch") or 0,0,0)).LookVector)
		local cf=CFrame.new(pivot)*turn*CFrame.new(-pivot)
		for i=4,9 do if f[i] then f[i]=cf*f[i] end end
	end
	local frame={at=now,root=root.Position,parts={},rag=rag,torso=f[2],hand=f[9]}
	for part,i in rec.parts do
		if part.Parent==c then frame.parts[part]=f[i] or part.CFrame end
	end
	return frame,rec
end
local labHistory={}
local labModel
local studio=game.RunService:IsStudio()
local function labFrame(now)
	local deck=workspace:FindFirstChild("MercerTestDeck")
	local model=deck and deck:FindFirstChild("LabTarget")
	if model~=labModel then labModel=model table.clear(labHistory) end
	if not model or not model:FindFirstChild("HumanoidRootPart") then return end
	local frame={at=now,root=model.HumanoidRootPart.Position,parts={}}
	for _,part in model:GetChildren() do
		if part:IsA("BasePart") and G.body[part.Name] then frame.parts[part]=part.CFrame end
	end
	return frame
end
local function selectFrame(history,current,now,rewind)
	local chosen=current
	for _,f in history do
		if f.rag==current.rag and (f.root-current.root).Magnitude<6 and now-f.at<=.19 and math.abs(now-f.at-rewind)<math.abs(now-chosen.at-rewind) then chosen=f end
	end
	return chosen
end
local elapsed=0
game.RunService.Heartbeat:Connect(function(dt)
	elapsed+=dt
	if elapsed<.05 then return end
	elapsed=0
	local list=Players:GetPlayers()
	local active=false
	for _,p in list do if p:GetAttribute("SMWeaponState")=="Aiming" then active=true break end end
	if not active then return end
	local now=workspace:GetServerTimeNow()
	if studio then
		local f=labFrame(now)
		if f then
			if #labHistory>=6 then table.remove(labHistory,1) end
			table.insert(labHistory,f)
		end
	end
	for _,p in list do
		local frame,rec=capture(p,now)
		if frame then
			local history=rec.history
			if #history>=6 then table.remove(history,1) end
			table.insert(history,frame)
		end
	end
end)
Players.PlayerRemoving:Connect(function(p) records[p]=nil end)
function H.cast(player,point,stamp,muzzle,range)
	local now=workspace:GetServerTimeNow()
	local ping=player:GetNetworkPing()
	local rewind=math.clamp(now-stamp+math.min(.06,ping*.6),0,math.min(.18,ping*1.6+.055))
	local frame=capture(player,now)
	if not frame then return end
	local char=player.Character
	local center=frame.torso and frame.torso.Position or char.Head.Position
	local tip=muzzle.WorldCFrame
	if frame.hand and char:FindFirstChild("RightHand") then
		tip=frame.hand*char.RightHand.CFrame:ToObjectSpace(tip)
	end
	local origin=center+G.align(center,tip,point):VectorToWorldSpace(tip.Position-center)
	if (origin-center).Magnitude>5 or (point-origin).Magnitude<.05 then return end
	local exclude={char}
	local targets={}
	for _,p in Players:GetPlayers() do
		if p~=player and p.Character then
			local rec=records[p]
			local current=rec and rec.char==p.Character and rec.history[#rec.history]
			if not current or now-current.at>.09 then current,rec=capture(p,now) end
			if current then
				table.insert(exclude,p.Character)
				table.insert(targets,selectFrame(rec.history,current,now,rewind))
			end
		end
	end
	if studio then
		local f=labFrame(now)
		if f then
			table.insert(exclude,labModel)
			table.insert(targets,selectFrame(labHistory,f,now,rewind))
		end
	end
	local guard=G.cast(center,origin-center,table.clone(exclude))
	if guard then return center,guard.Position,guard,0 end
	local unit=(point-origin).Unit
	local hit=G.cast(origin,unit*range,exclude)
	local best=hit and hit.Distance or range
	local torso
	for _,f in targets do
		local offset=f.root-origin
		if offset:Dot(unit)>-6 and offset:Cross(unit).Magnitude<7 then
			for part,cf in f.parts do
				if not part.Parent then continue end
				if studio and part.Name=="Head" then
					player:SetAttribute("SMTestHeadDelta",math.round((point-cf.Position).Magnitude*100)/100)
				end
				local d=G.box(origin,unit,cf,part.Size,best)
				if d and d<best then
					best=d
					hit={Instance=part,Position=origin+unit*d,Normal=-unit,Material=part.Material}
					torso=f.torso
				end
			end
		end
	end
	return origin,origin+unit*best,hit,rewind,torso
end
return H
