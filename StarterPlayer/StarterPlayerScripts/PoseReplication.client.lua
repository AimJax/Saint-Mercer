local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("SMCharacterPose")
local states = {}
local elapsed = 0

local function remove(s)
	for _, name in ipairs({"Waist", "Neck"}) do
		local j = s[name]
		if j and j.Parent then j.Transform = j.Transform * (s[name .. "Offset"] or CFrame.identity):Inverse() end
		s[name .. "Offset"] = CFrame.identity
	end
end

remote.OnClientEvent:Connect(function(owner, character, a, b, c, d)
	if owner == player or not owner or owner.Character ~= character then return end
	local s = states[owner]
	if not s or s.character ~= character then
		if s then remove(s) end
		s = {character = character, values = {0,0,0,0}, nextSearch = 0}
		states[owner] = s
	end
	s.target = {a,b,c,d}
	s.received = os.clock()
end)

Players.PlayerRemoving:Connect(function(owner)
	if states[owner] then remove(states[owner]); states[owner] = nil end
end)

RunService.PreAnimation:Connect(function()
	for _, s in pairs(states) do remove(s) end
end)

RunService.PreSimulation:Connect(function(dt)
	elapsed += dt
	if elapsed >= 0.1 then
		elapsed %= 0.1
		local character = player.Character
		if character then
			remote:FireServer(character, character:GetAttribute("SMPoseLeanPitch") or 0, character:GetAttribute("SMPoseLeanRoll") or 0, character:GetAttribute("SMPoseHeadYaw") or 0, character:GetAttribute("SMPoseHeadPitch") or 0)
		end
	end
	local now = os.clock()
	for owner, s in pairs(states) do
		local character = s.character
		if owner.Character ~= character or not character.Parent then
			remove(s)
			states[owner] = nil
			continue
		end
		if now >= s.nextSearch then
			s.nextSearch = now + 0.5
			for _, name in ipairs({"Waist","Neck"}) do
				if not s[name] or not s[name]:IsDescendantOf(character) then
					s[name] = nil
					for _, joint in ipairs(character:GetDescendants()) do
						if joint.Name == name and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
							s[name] = joint
							break
						end
					end
				end
			end
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local target = now - s.received < 0.5 and humanoid and humanoid.Health > 0 and not humanoid.SeatPart and s.target or {0,0,0,0}
		local alpha = 1 - math.exp(-14 * dt)
		for i = 1,4 do s.values[i] += (target[i] - s.values[i]) * alpha end
		local v = s.values
		local offsets = {Waist = CFrame.Angles(v[1],0,v[2]), Neck = CFrame.Angles(0,v[3],0) * CFrame.Angles(v[4],0,0)}
		for name, offset in pairs(offsets) do
			local joint = s[name]
			if joint and joint:IsDescendantOf(character) then
				joint.Transform = joint.Transform * offset
				s[name .. "Offset"] = offset
			end
		end
	end
end)
