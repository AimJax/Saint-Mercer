local Stack=require(script.Parent:WaitForChild("MotionStack"))
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Pose = require(script.Parent:WaitForChild("LocalPoseState"))
local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("SMCharacterPose")
local states = {}
local elapsed = 0
local sentAt = -math.huge
local sentCharacter
local sentValues
local zero = {0,0,0,0}
local names = {"Waist", "Neck"}
local EPSILON = math.rad(0.01)

local function remove(s)
	for _, name in ipairs(names) do
		local j = s[name]
		local offset = s[name .. "Offset"]
		if offset and j and j.Parent then j.Transform = j.Transform * offset:Inverse() end
		s[name .. "Offset"] = nil
	end
end

remote.OnClientEvent:Connect(function(packet)
	if typeof(packet) ~= "buffer" or buffer.len(packet) % 12 ~= 0 or buffer.len(packet) > 192 then return end
	local now = os.clock()
	for offset = 0, buffer.len(packet) - 12, 12 do
		local owner = Players:GetPlayerByUserId(buffer.readf64(packet, offset))
		local character = owner and owner.Character
		if not owner or owner == player or not character then continue end
		local s = states[owner]
		if not s or s.character ~= character then
			if s then remove(s) end
			s = {character = character, values = {0,0,0,0}, nextSearch = 0}
			states[owner] = s
		end
		s.target = {math.rad(buffer.readi8(packet,offset+8)),math.rad(buffer.readi8(packet,offset+9)),math.rad(buffer.readi8(packet,offset+10)),math.rad(buffer.readi8(packet,offset+11))}
		s.received = now
	end
end)

Players.PlayerRemoving:Connect(function(owner)
	if states[owner] then remove(states[owner]); states[owner] = nil end
end)

Stack.undo(4,function()
	for _, s in pairs(states) do remove(s) end
end)

Stack.apply(4,function(dt)
	elapsed += dt
	if elapsed >= 0.1 then
		elapsed %= 0.1
		local character = player.Character
		if character then
			local values = {Pose.Get(character)}
			local now = os.clock()
			local changed = character ~= sentCharacter or not sentValues or now - sentAt >= 0.8
			if not changed then
				for i = 1,4 do
					if math.abs(values[i] - sentValues[i]) >= math.rad(1) then changed = true; break end
				end
			end
			if changed then
				remote:FireServer(character, table.unpack(values,1,4))
				sentCharacter, sentValues, sentAt = character, values, now
			end
		end
	end
	local now = os.clock()
	local alpha = 1 - math.exp(-14 * dt)
	for owner, s in pairs(states) do
		local character = s.character
		if owner.Character ~= character or not character.Parent or now - s.received > 1.2 then
			remove(s)
			states[owner] = nil
			continue
		end
		if now >= s.nextSearch then
			s.nextSearch = now + 0.5
			for _, name in ipairs(names) do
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
		local target = now - s.received < 0.65 and humanoid and humanoid.Health > 0 and not humanoid.SeatPart and s.target or zero
		for i = 1,4 do
			s.values[i] += (target[i] - s.values[i]) * alpha
			if target[i] == 0 and math.abs(s.values[i]) < EPSILON then s.values[i] = 0 end
		end
		local v = s.values
		local waist, neck = s.Waist, s.Neck
		if (v[1] ~= 0 or v[2] ~= 0) and waist and waist:IsDescendantOf(character) then
			local offset = CFrame.Angles(v[1],0,v[2])
			waist.Transform = waist.Transform * offset
			s.WaistOffset = offset
		end
		if (v[3] ~= 0 or v[4] ~= 0) and neck and neck:IsDescendantOf(character) then
			local offset = CFrame.Angles(0,v[3],0) * CFrame.Angles(v[4],0,0)
			neck.Transform = neck.Transform * offset
			s.NeckOffset = offset
		end
	end
end)
