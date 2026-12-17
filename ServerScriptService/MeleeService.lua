local RS=game.ReplicatedStorage
local Players=game.Players
local config=require(RS.MeleeConfig)
local damage=require(script.Parent.DamageService)
local spend=script.Parent.StaminaService:WaitForChild("SpendMelee")
local studio=game.RunService:IsStudio()
local function trace(p,message)
	if studio then p:SetAttribute("SMFightTrace",message) end
end

local function valid(h)
	return h and h.Health>0 and not h.Sit and not h.PlatformStand and not h:GetAttribute("SMRagdolled")
		and not h.Parent:FindFirstChildOfClass("ForceField")
end
local function available(inv,c)
	if not inv or not c or inv.player.Character~=c or inv.held or inv.transfer or inv.busy or inv.reload
		or inv.menu or c:FindFirstChildOfClass("Tool") or c:FindFirstChild("SMHeldItem") then return end
	local h=c:FindFirstChildOfClass("Humanoid")
	local r=c:FindFirstChild("HumanoidRootPart")
	if not h or not r or h.Health<=0 or h.Sit or h.PlatformStand or h:GetAttribute("SMRagdolled")
		or h:GetAttribute("SMCrouched") or h:GetAttribute("SMProne")
		or (h:GetAttribute("SMHardLandingUntil") or 0)>os.clock() then return end
	local state=h:GetState()
	if state~=Enum.HumanoidStateType.Running and state~=Enum.HumanoidStateType.Landed then return end
	if (r.AssemblyLinearVelocity*Vector3.new(1,0,1)).Magnitude>16 then return end
	return h,r
end

-- One short overlap per sample, then line of sight only for plausible bodies.
local function pick(c,r)
	local origin=r.Position+Vector3.yAxis*.65
	local overlap=OverlapParams.new()
	overlap.FilterDescendantsInstances={c}
	local seen={}
	local best,score
	for _,part in workspace:GetPartBoundsInRadius(origin,config.Reach,overlap) do
		local model=part.Parent
		if seen[model] or not model:IsA("Model") then continue end
		seen[model]=true
		local h=model:FindFirstChildOfClass("Humanoid")
		local target=model:FindFirstChild("HumanoidRootPart")
		if not target or not valid(h) then continue end
		local offset=target.Position-r.Position
		local distance=offset.Magnitude
		if distance<.05 or distance>config.Reach or math.abs(offset.Y)>config.Height then continue end
		local dot=offset.Unit:Dot(r.CFrame.LookVector)
		local rank=distance-2*dot
		if dot<config.Arc or (score and rank>=score) then continue end
		local ray=RaycastParams.new()
		ray.FilterDescendantsInstances={c,model}
		ray.RespectCanCollide=true
		if workspace:Raycast(origin,offset,ray) then continue end
		best,score=h,rank
	end
	return best
end

return function(inventories)
	local remote=Instance.new("RemoteEvent")
	remote.Name="SMMelee"
	local function nearby(action,c,...)
		local r=c:FindFirstChild("HumanoidRootPart")
		if not r then return end
		for _,viewer in Players:GetPlayers() do
			local root=viewer.Character and viewer.Character:FindFirstChild("HumanoidRootPart")
			if root and (root.Position-r.Position).Magnitude<=185 then
				remote:FireClient(viewer,action,c,...)
			end
		end
	end
	local function impact(c,r,h,index)
		local victim=h.Parent
		local other=Players:GetPlayerFromCharacter(victim)
		local target=victim.HumanoidRootPart
		local dir=target.CFrame:VectorToObjectSpace((r.Position-target.Position).Unit)
		local block=h:GetAttribute("SMGuard") and -dir.Z>=config.BlockArc
		if block and other then
			local inv=inventories[other]
			block=available(inv,victim) and os.clock()>=(inv.punchUntil or 0)
				and spend:Invoke(other,config.BlockCost,config.Rest)
			if not block then h:SetAttribute("SMGuard",nil) end
		end
		local amount=config.Chain[index].Damage
		local dealt=damage.Apply(h,block and amount*config.Chip or amount,"Melee")
		if dealt>0 then
			h:SetAttribute("SMLastHitRegion","UpperTorso")
			h:SetAttribute("SMMeleeDamage",dealt)
			nearby("Impact",victim,dir,block==true,dealt,c)
		end
		return dealt
	end
	local function release(inv)
		inv.guard=nil inv.pendingGuard=nil
		if inv.fighter then inv.fighter:SetAttribute("SMGuard",nil) end
	end
	local function guard(inv,h,c)
		if inv.guard or h:GetAttribute("SMExhausted") then return end
		if not spend:Invoke(inv.player,config.GuardDrain*config.GuardStep,config.Rest) then return end
		local token={}
		inv.guard=token
		h:SetAttribute("SMGuard",true)
		task.spawn(function()
			while inv.guard==token do
				task.wait(config.GuardStep)
				if inv.guard~=token then return end
				if not available(inv,c) or not spend:Invoke(inv.player,config.GuardDrain*config.GuardStep,config.Rest) then
					release(inv)
				end
			end
		end)
	end
	local function setup(p)
		p:GetAttributeChangedSignal("SMHeldId"):Connect(function()
			local inv=inventories[p]
			if inv and inv.held then release(inv) inv.swing=nil end
		end)
		p.CharacterRemoving:Connect(function()
			local inv=inventories[p]
			if inv then
				release(inv)
				inv.fighter,inv.swing,inv.menu,inv.punchUntil,inv.chain=nil,nil,nil,nil,nil
			end
		end)
	end
	for _,p in Players:GetPlayers() do setup(p) end
	Players.PlayerAdded:Connect(setup)
	Players.PlayerRemoving:Connect(function(p)
		if inventories[p] then release(inventories[p]) end
	end)

	remote.OnServerEvent:Connect(function(p,action,c,...)
		local inv=inventories[p]
		if not inv then return end
		local now=os.clock()
		local function reject(reason)
			trace(p,reason)
			if action=="Punch" then remote:FireClient(p,"Denied",c) end
		end
		if c~=p.Character or not c or select("#",...)~=0 or type(action)~="string" then trace(p,"Invalid") return end
		if action=="Down" then release(inv) return end
		if action=="Menu" or action=="Resume" then
			inv.menu=action=="Menu"
			if inv.menu then release(inv) inv.swing=nil end
			return
		end
		if now-(inv.rateAt or -2)>1 then inv.rateAt=now inv.requests=0 end
		inv.requests+=1
		if inv.requests>22 then trace(p,"Rate") return end
		local h,r=available(inv,c)
		if not h then return reject("State") end
		inv.fighter=h
		local ready=inv.punchUntil or 0
		if action=="Guard" then
			if now>=ready then guard(inv,h,c)
			elseif ready-now<.15 then
				local token=inv.swing
				task.delay(ready-now,function()
					if token and inv.swing==token and inv.pendingGuard==token and available(inv,c) then guard(inv,h,c) end
				end)
				inv.pendingGuard=token
			end
			return
		end
		if action~="Punch" then return reject("Invalid") end
		if now<ready-.065 then return reject("Recovery") end
		local index=now<=ready+config.Grace and inv.chain and inv.chain%3+1 or 1
		local strike=config.Chain[index]
		if not spend:Invoke(p,strike.Cost,config.Rest) then return reject("Stamina") end
		release(inv)
		local token={}
		local delay=math.max(ready-now,0)
		inv.chain,inv.swing,inv.punchUntil=index,token,now+delay+strike.Recovery
		nearby("Swing",c,index,workspace:GetServerTimeNow()+delay)
		trace(p,"Windup "..index.." / "..h:GetAttribute("SMStamina"))
		task.delay(delay+strike.Contact,function()
			for sample=1,3 do
				if inv.swing~=token or not available(inv,c) or not p.Parent or os.clock()>inv.punchUntil then trace(p,"Cancelled") return end
				trace(p,"Active "..index)
				local target=pick(c,r)
				if target then
					local dealt=impact(c,r,target,index)
					trace(p,"Hit "..index.." / "..string.format("%.1f",dealt))
					return
				end
				if sample<3 then task.wait(config.Window/2) end
			end
			trace(p,"Miss "..index)
			nearby("Miss",c)
		end)
	end)
	remote.Parent=RS
	if studio then require(script.Parent.MeleeLab)(impact) end
end
