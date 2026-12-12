local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remote = Instance.new("UnreliableRemoteEvent")
remote.Name = "SMCharacterPose"
remote.Parent = ReplicatedStorage

local last = {}
local limits = {math.rad(8), math.rad(12), math.rad(55), math.rad(22)}

remote.OnServerEvent:Connect(function(player, character, a, b, c, d)
	if character ~= player.Character or not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end
	local now = os.clock()
	if now - (last[player] or -math.huge) < 0.075 then return end
	last[player] = now
	local values = {a, b, c, d}
	for i = 1, 4 do
		local value = values[i]
		if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then return end
		values[i] = math.clamp(value, -limits[i], limits[i])
	end
	if humanoid.SeatPart then values = {0, 0, 0, 0} end
	remote:FireAllClients(player, character, table.unpack(values, 1, 4))
end)

Players.PlayerRemoving:Connect(function(player)
	last[player] = nil
end)
