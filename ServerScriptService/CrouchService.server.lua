local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Crawl=require(RS:WaitForChild("CrawlConfig"))
local remote = Instance.new("RemoteEvent")
remote.Name = "SMCrouchRequest"
remote.Parent = RS
local active = {}

local function reset(h)
	h:SetAttribute("SMCrawlSpeed",Crawl.Speed)
	h:SetAttribute("SMProne", false)
	h:SetAttribute("SMCrouched", false)
end

local function grounded(h)
	local state = h:GetState()
	return h.Health > 0 and not h.SeatPart and not h:GetAttribute("SMRagdolled")
		and h.FloorMaterial ~= Enum.Material.Air
		and (state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.Landed)
end

local function clear(s, prone)
	local r = s.root
	if not r.Parent then return false end
	local cf = r.CFrame
	-- Retain the normal root collider and hip height. Check visual extension and headroom.
	if prone then return Crawl.blocker(s.h,r,cf,s.params)==nil end
	return not workspace:Blockcast(CFrame.new(r.Position - Vector3.yAxis), Vector3.new(1.9,.4,1),
		Vector3.yAxis * 3.35, s.params)
end

local function bind(player, character)
	local h = character:WaitForChild("Humanoid",10)
	local r = character:WaitForChild("HumanoidRootPart",10)
	if not h or not r or player.Character ~= character then return end
	if not h:FindFirstChildOfClass("Animator") then Instance.new("Animator",h) end
	reset(h)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {character}
	params.RespectCanCollide = true
	active[player] = {h=h,root=r,params=params,stanceAt=0}
	h.Died:Connect(function() reset(h) end)
	h:GetAttributeChangedSignal("SMRagdolled"):Connect(function()
		if h:GetAttribute("SMRagdolled") then reset(h) end
	end)
	h.StateChanged:Connect(function(_, state)
		if state == Enum.HumanoidStateType.Seated or state == Enum.HumanoidStateType.Swimming
			or state == Enum.HumanoidStateType.Climbing then reset(h) end
	end)
end

local function setup(player)
	player.CharacterAdded:Connect(function(c) bind(player,c) end)
	player.CharacterRemoving:Connect(function() active[player]=nil end)
	if player.Character then task.spawn(bind, player, player.Character) end
end
Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(function(p) active[p]=nil end)
for _,p in Players:GetPlayers() do setup(p) end

remote.OnServerEvent:Connect(function(p,c,action)
	local s=active[p]
	if not s or c~=p.Character or s.h.Parent~=c then return end
	local h,now=s.h,os.clock()
	if not grounded(h) or p:GetAttribute("SMWeaponTransition") or (h:GetAttribute("SMHardLandingUntil") or 0)>os.clock() then return end
	local rise=action=="SprintRise"
	if rise and (not h:GetAttribute("SMCrouched") or h:GetAttribute("SMExhausted")~=false
		or (h:GetAttribute("SMStamina") or 0)<=0 or p:GetAttribute("SMReloadEnd")) then return end
	if (action=="Crouch" or action=="Prone" or rise) and now>=s.stanceAt then
		s.stanceAt=now+.15
		local prone=action=="Prone" and not h:GetAttribute("SMProne")
		local crouch=action=="Crouch" and (not h:GetAttribute("SMCrouched") or h:GetAttribute("SMProne"))
		if not clear(s,prone) then return end
		-- Stamp the actual change even when nobody is currently observing.
		local clock=workspace:GetServerTimeNow()
		local from=h:GetAttribute("SMProne") and "Prone" or h:GetAttribute("SMCrouched") and "Crouch" or "Stand"
		s.safe=prone and s.root.CFrame or nil
		local still=not rise and c.HumanoidRootPart.AssemblyLinearVelocity.Magnitude<.5
		h:SetAttribute("SMFromPose",still and clock-(s.lastPose or 0)>1.3 and from or "")
		s.lastPose=clock
		h:SetAttribute("SMPoseAt",clock)
		h:SetAttribute("SMRiseAt",rise and from=="Prone" and clock or nil)
		h:SetAttribute("SMProne",prone)
		h:SetAttribute("SMCrouched",prone or crouch)
	end
end)

local elapsed=0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	elapsed+=dt
	if elapsed<.05 then return end
	elapsed=0
	for p,s in active do
		local h=s.h
		if not h:GetAttribute("SMProne") then continue end
		if not grounded(h) then
			if clear(s,false) then reset(h) end
			continue
		end
		local root=s.root
		local hit=Crawl.blocker(h,root,root.CFrame,s.params)
		if not hit then
			s.safe=root.CFrame
		else
			-- Correct only a recent, still valid move into a surface. Never
			-- teleport to an old sample after a respawn or a platform move.
			local safe=s.safe
			local v=root.AssemblyLinearVelocity
			local n=hit.Normal
			if v:Dot(n)<0 then root.AssemblyLinearVelocity=v-n*v:Dot(n) end
			if safe and (safe.Position-root.Position).Magnitude<.8
				and (root.Position-safe.Position):Dot(n)<=0
				and not Crawl.blocker(h,root,safe,s.params) then
				root.CFrame=safe
			end
		end
	end
end)
