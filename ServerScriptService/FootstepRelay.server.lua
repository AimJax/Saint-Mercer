local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remote = Instance.new("RemoteEvent")
remote.Name = "SMFootstepEvent"
remote.Parent = ReplicatedStorage

local last = {}
remote.OnServerEvent:Connect(function(player, character, foot)
	if character ~= player.Character or not character then return end
	if foot ~= "LeftFoot" and foot ~= "RightFoot" and foot ~= "HumanoidRootPart" then return end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or humanoid.SeatPart then return end
	local impact = foot == "HumanoidRootPart"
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
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			local otherRoot = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if otherRoot and (otherRoot.Position - root.Position).Magnitude <= 60 then
				remote:FireClient(other, player, character, foot)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	last[player] = nil
end)
