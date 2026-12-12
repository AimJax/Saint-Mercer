local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local remote = Instance.new("UnreliableRemoteEvent")
remote.Name = "SMFootstepEvent"
remote.Parent = ReplicatedStorage

local last = {}
local pending = {}
local elapsed = 0

remote.OnServerEvent:Connect(function(player, character, foot, impactSpeed)
	if not character or character ~= player.Character then return end
	if foot ~= "LeftFoot" and foot ~= "RightFoot" and foot ~= "HumanoidRootPart" then return end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or humanoid.SeatPart then return end
	local impact = foot == "HumanoidRootPart"
	if impact then
		if typeof(impactSpeed) ~= "number" or impactSpeed ~= impactSpeed or impactSpeed < 12 or impactSpeed > 160 then return end
		impactSpeed = math.floor(impactSpeed + 0.5)
	else
		impactSpeed = nil
	end
	local now = os.clock()
	local entry = last[player]
	if not entry or entry.character ~= character then
		entry = {character = character, step = -math.huge, impact = -math.huge}
		last[player] = entry
	end
	local key = impact and "impact" or "step"
	if now - entry[key] < (impact and 0.2 or 0.1) then return end
	entry[key] = now
	local velocity = root.AssemblyLinearVelocity
	if not impact and Vector3.new(velocity.X, 0, velocity.Z).Magnitude < 0.5 then return end
	local events = pending[player]
	if not events then events = {}; pending[player] = events end
	if #events >= 2 then return end
	table.insert(events, {character, foot, now, impactSpeed})
end)

Players.PlayerRemoving:Connect(function(player)
	last[player] = nil
	pending[player] = nil
end)

RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.05 then return end
	elapsed %= 0.05
	if not next(pending) then return end
	local events = pending
	pending = {}
	local sources = {}
	local now = os.clock()
	for owner, items in pairs(events) do
		local character = owner.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			for _, item in ipairs(items) do
				if item[1] == character and now - item[3] <= 0.2 then
					table.insert(sources, {owner = owner, character = character, foot = item[2], position = root.Position, impactSpeed = item[4], range = item[2] ~= "HumanoidRootPart" and character:FindFirstChildOfClass("Humanoid") and character:FindFirstChildOfClass("Humanoid"):GetAttribute("SMCrouched") == true and 12 or 50})
				end
			end
		end
	end
	for _, observer in ipairs(Players:GetPlayers()) do
		local root = observer.Character and observer.Character:FindFirstChild("HumanoidRootPart")
		if not root then continue end
		local candidates = {}
		for _, source in ipairs(sources) do
			if source.owner == observer then continue end
			local delta = source.position - root.Position
			local distance = delta:Dot(delta)
			if distance <= source.range * source.range then
				table.insert(candidates, {source = source, score = distance * (source.foot == "HumanoidRootPart" and 0.7 or 1)})
			end
		end
		table.sort(candidates, function(a,b) return a.score < b.score end)
		local batch = {}
		for i = 1, math.min(8, #candidates) do
			local source = candidates[i].source
			table.insert(batch, {source.owner, source.character, source.foot, source.impactSpeed})
		end
		if #batch > 0 then remote:FireClient(observer, batch) end
	end
end)
