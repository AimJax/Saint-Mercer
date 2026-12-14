local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local remote = Instance.new("RemoteEvent")
remote.Name = "SMCrouchRequest"
remote.Parent = RS
local active = {}

local function reset(h)
	h:SetAttribute("SMLean", 0)
	h:SetAttribute("SMProne", false)
	h:SetAttribute("SMCrouched", false)
end

local function grounded(h)
	local state = h:GetState()
	return h.Health > 0 and not h.SeatPart and not h:GetAttribute("SMRagdolled")
		and h.FloorMaterial ~= Enum.Material.Air
		and (state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.Landed)
end

local function clear(s, side, prone)
	local r = s.root
	if not r.Parent then return false end
	local cf = r.CFrame
	if side ~= 0 then
		local origin = r.Position + Vector3.yAxis * (s.h:GetAttribute("SMCrouched") and .25 or 1)
		return not workspace:Spherecast(origin, .48, cf.RightVector * side * 1.05, s.params)
	end
	-- Retain the normal root collider and hip height. Check visual extension and headroom.
	if prone then
		local base = r.Position - Vector3.yAxis * (s.h.HipHeight + r.Size.Y/2 - .85)
		return not workspace:Spherecast(base,.6,cf.LookVector * 3,s.params)
			and not workspace:Spherecast(base,.6,cf.LookVector * -3,s.params)
	end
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

remote.OnServerEvent:Connect(function(p,c,action,value)
	local s=active[p]
	if not s or c~=p.Character or s.h.Parent~=c then return end
	local h,now=s.h,os.clock()
	if action=="Lean" and value==0 then
		s.pending=nil
		h:SetAttribute("SMLean",0)
		return
	end
	if not grounded(h) or p:GetAttribute("SMWeaponTransition") or (h:GetAttribute("SMHardLandingUntil") or 0)>os.clock() then return end
	if action=="Lean" then
		if value~=-1 and value~=1 or h:GetAttribute("SMProne") then return end
		s.pending=value
	elseif (action=="Crouch" or action=="Prone") and now>=s.stanceAt then
		s.stanceAt=now+.15
		local prone=action=="Prone" and not h:GetAttribute("SMProne")
		local crouch=action=="Crouch" and (not h:GetAttribute("SMCrouched") or h:GetAttribute("SMProne"))
		if not clear(s,0,prone) then return end
		s.pending=nil
		h:SetAttribute("SMLean",0)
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
		local side=s.pending or h:GetAttribute("SMLean") or 0
		s.pending=nil
		if side~=0 then
			if not grounded(h) or p:GetAttribute("SMWeaponTransition") or h:GetAttribute("SMProne")
				or s.root.AssemblyLinearVelocity.Magnitude>16 or not clear(s,side,false) then side=0 end
			if h:GetAttribute("SMLean")~=side then h:SetAttribute("SMLean",side) end
		end
		if h:GetAttribute("SMProne") and (not grounded(h) or not clear(s,0,true)) then
			if clear(s,0,false) then reset(h) end
		end
	end
end)
