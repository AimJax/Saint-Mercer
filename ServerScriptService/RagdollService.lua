local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")
local Ragdoll = {}
local records = {}
local random = Random.new()
local group = "SMRagdoll"
pcall(function() PhysicsService:RegisterCollisionGroup(group) end)
PhysicsService:CollisionGroupSetCollidable(group, group, false)
local function ownership(root, server)
	pcall(function()
		if server then root:SetNetworkOwner(nil) else root:SetNetworkOwnershipAuto() end
	end)
end

local function prepare(h)
	if records[h] then return records[h] end
	local character = h.Parent
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	h.BreakJointsOnDeath = false
	local r = {character = character, root = root, joints = {}, parts = {}, active = false}
	records[h] = r
	h:SetAttribute("SMRagdolled", false)
	h.Died:Connect(function() Ragdoll.Activate(h, math.huge) end)
	h.Destroying:Connect(function() records[h] = nil end)
	return r
end

local function connectJoint(r, joint, folder)
	local p0, p1, a0, a1
	if joint:IsA("Motor6D") then
		p0, p1 = joint.Part0, joint.Part1
		if not p0 or not p1 then return end
		a0 = Instance.new("Attachment")
		a1 = Instance.new("Attachment")
		a0.CFrame, a1.CFrame = joint.C0, joint.C1
		a0.Parent, a1.Parent = p0, p1
	elseif joint:IsA("AnimationConstraint") then
		local first, second = joint.Attachment0, joint.Attachment1
		if not first or not second then return end
		p0, p1 = first.Parent, second.Parent
		if not p0:IsA("BasePart") or not p1:IsA("BasePart") then return end
		a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.CFrame, a1.CFrame = first.CFrame, second.CFrame
		a0.Parent, a1.Parent = p0, p1
	else return end
	if not p0:IsDescendantOf(r.character) or not p1:IsDescendantOf(r.character) or p0 == r.root or p1 == r.root then
		a0:Destroy(); a1:Destroy(); return
	end
	local socket = Instance.new("BallSocketConstraint")
	socket.Attachment0, socket.Attachment1 = a0, a1
	socket.LimitsEnabled = true
	socket.UpperAngle = joint.Name == "Neck" and 35 or 65
	socket.TwistLimitsEnabled = true
	socket.TwistLowerAngle, socket.TwistUpperAngle = -40, 40
	socket.MaxFrictionTorque = 8
	socket.Parent = folder
	table.insert(r.joints, {joint = joint, enabled = joint.Enabled, a0 = a0, a1 = a1})
	joint.Enabled = false
end

function Ragdoll.Activate(h, duration)
	local r = records[h] or prepare(h)
	if not r then return end
	if r.active then
		r.untilTime = math.max(r.untilTime, os.clock() + duration)
		return
	end
	r.active = true
	r.untilTime = os.clock() + duration
	r.hipHeight = h.HipHeight
	r.requiresNeck = h.RequiresNeck
	r.autoRotate = h.AutoRotate
	h.RequiresNeck = false
	h:SetAttribute("SMCrouched", false)
	h:SetAttribute("SMRagdolled", true)
	h.AutoRotate = false
	h.PlatformStand = true
	h:ChangeState(Enum.HumanoidStateType.Physics)
	ownership(r.root, true)
	local folder = Instance.new("Folder")
	folder.Name = "SMRagdollConstraints"
	folder.Parent = r.character
	r.folder = folder
	for _, object in ipairs(r.character:GetDescendants()) do
		if object:IsA("Motor6D") or object:IsA("AnimationConstraint") then
			connectJoint(r, object, folder)
		elseif object:IsA("BasePart") and object.Parent == r.character then
			r.parts[object] = {collide = object.CanCollide, group = object.CollisionGroup}
			object.CollisionGroup = group
			object.CanCollide = object ~= r.root
		end
	end
	ownership(r.root, true)
	for part in pairs(r.parts) do ownership(part, true) end
end

function Ragdoll.BeginAir(h)
	local r = records[h]
	if not r or r.active or h.Health <= 0 then return false end
	Ragdoll.Activate(h, 0)
	if not r.active then return false end
	r.airborne = true
	r.nextFlail = 0
	return true
end

function Ragdoll.FinishAir(h, duration)
	local r = records[h]
	if not r or not r.airborne then return end
	r.airborne = false
	r.untilTime = os.clock() + duration
end

local function recover(h, r, floor)
	local root = r.root
	local forward = root.CFrame.LookVector
	local flat = Vector3.new(forward.X, 0, forward.Z)
	if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
	local position = Vector3.new(root.Position.X, floor.Position.Y + r.hipHeight + root.Size.Y * 0.5 + 0.15, root.Position.Z)
	root.Anchored = true
	root.CFrame = CFrame.lookAt(position, position + flat.Unit)
	for _, entry in ipairs(r.joints) do
		if entry.joint.Parent then entry.joint.Enabled = entry.enabled end
		entry.a0:Destroy()
		entry.a1:Destroy()
	end
	table.clear(r.joints)
	if r.folder then r.folder:Destroy(); r.folder = nil end
	for part, saved in pairs(r.parts) do
		if part.Parent then
			part.CanCollide = saved.collide
			part.CollisionGroup = saved.group
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
		end
	end
	table.clear(r.parts)
	h.RequiresNeck = r.requiresNeck
	h.AutoRotate = r.autoRotate
	h.PlatformStand = false
	root.Anchored = false
	h:ChangeState(Enum.HumanoidStateType.GettingUp)
	r.active = false
	h:SetAttribute("SMRagdolled", false)
	ownership(root, false)
end

local function bind(player, character)
	local h = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if h and root and player.Character == character then prepare(h) end
end
local function setup(player)
	player.CharacterAdded:Connect(function(character) bind(player, character) end)
	if player.Character then task.spawn(bind, player, player.Character) end
end
Players.PlayerAdded:Connect(setup)
for _, player in ipairs(Players:GetPlayers()) do setup(player) end

local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.1 then return end
	elapsed = 0
	for h, r in pairs(records) do
		if not h.Parent or not r.root.Parent then records[h] = nil; continue end
		if not r.active or h.Health <= 0 then continue end
		if r.airborne then
			if os.clock() >= r.nextFlail and r.root.AssemblyLinearVelocity.Y < -20 then
				r.nextFlail = os.clock() + random:NextNumber(0.18, 0.32)
				for part in pairs(r.parts) do
					if part.Parent and (part.Name:find("LowerArm") or part.Name:find("LowerLeg")) then
						local axis = Vector3.new(random:NextNumber(-1, 1), random:NextNumber(-0.5, 0.5), random:NextNumber(-1, 1))
						part:ApplyAngularImpulse(axis * part.AssemblyMass * 2.5)
					end
				end
			end
			continue
		end
		if os.clock() < r.untilTime then continue end
		local root = r.root
		if root.AssemblyLinearVelocity.Magnitude > 8 or root.AssemblyAngularVelocity.Magnitude > 5 then continue end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {r.character}
		params.RespectCanCollide = true
		params.IgnoreWater = true
		local floor = workspace:Raycast(root.Position, Vector3.new(0, -5, 0), params)
		if not floor or floor.Normal.Y < 0.5 then continue end
		local center = Vector3.new(root.Position.X, floor.Position.Y + 0.35 + (r.hipHeight + root.Size.Y * 0.5 + 1.5) / 2, root.Position.Z)
		local overlap = OverlapParams.new()
		overlap.FilterType = Enum.RaycastFilterType.Exclude
		overlap.FilterDescendantsInstances = {r.character}
		overlap.RespectCanCollide = true
		local blocked = false
		for _, part in ipairs(workspace:GetPartBoundsInBox(CFrame.new(center), Vector3.new(root.Size.X, r.hipHeight + root.Size.Y * 0.5 + 1.5, root.Size.Z), overlap)) do
			if part ~= floor.Instance then blocked = true; break end
		end
		if not blocked then recover(h, r, floor) end
	end
end)

return Ragdoll
