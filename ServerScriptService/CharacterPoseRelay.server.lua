local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local remote = Instance.new("UnreliableRemoteEvent")
remote.Name = "SMCharacterPose"
remote.Parent = ReplicatedStorage

local poses = {}
local limits = {8, 12, 55, 22}
local elapsed = 0
local tickIndex = 0

remote.OnServerEvent:Connect(function(player, character, a, b, c, d)
	if not character or character ~= player.Character then return end
	local now = os.clock()
	local previous = poses[player]
	if previous and now - previous.time < 0.075 then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end
	local values = {a,b,c,d}
	for i = 1,4 do
		local value = values[i]
		if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then return end
		values[i] = math.round(math.clamp(math.deg(value), -limits[i], limits[i]))
	end
	if humanoid.SeatPart then values = {0,0,0,0} end
	poses[player] = {character = character, time = now, values = values}
end)

Players.PlayerRemoving:Connect(function(player) poses[player] = nil end)

RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.1 then return end
	elapsed %= 0.1
	tickIndex += 1
	local now = os.clock()
	local players = Players:GetPlayers()
	local sources = {}
	local roots = {}
	for _, p in ipairs(players) do
		local character = p.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then roots[p] = root.Position end
		local pose = poses[p]
		if root and pose and pose.character == character and now - pose.time < 1.5 then
			table.insert(sources, {owner = p, position = root.Position, pose = pose})
		end
	end
	for _, observer in ipairs(players) do
		local position = roots[observer]
		if not position then continue end
		local candidates = {}
		for _, source in ipairs(sources) do
			if source.owner == observer then continue end
			local delta = source.position - position
			local distance = delta:Dot(delta)
			if distance <= 120 * 120 then
				table.insert(candidates, {source = source, distance = distance})
			end
		end
		table.sort(candidates, function(a,b)
			if a.distance == b.distance then return a.source.owner.UserId < b.source.owner.UserId end
			return a.distance < b.distance
		end)
		local count = 0
		for index = 1, math.min(16, #candidates) do
			local distance = candidates[index].distance
			local cadence = distance <= 900 and 1 or distance <= 3600 and 2 or 5
			if tickIndex % cadence == 0 then count += 1 end
		end
		if count == 0 then continue end
		local output = buffer.create(count * 12)
		local written = 0
		for index = 1, math.min(16, #candidates) do
			local item = candidates[index]
			local cadence = item.distance <= 900 and 1 or item.distance <= 3600 and 2 or 5
			if tickIndex % cadence ~= 0 then continue end
			local offset = written * 12
			buffer.writef64(output, offset, item.source.owner.UserId)
			for i = 1,4 do buffer.writei8(output, offset + 7 + i, item.source.pose.values[i]) end
			written += 1
		end
		remote:FireClient(observer, output)
	end
end)
