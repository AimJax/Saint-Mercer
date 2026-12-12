local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remote = Instance.new("RemoteEvent")
remote.Name = "SMCrouchRequest"
remote.Parent = ReplicatedStorage
local last = {}

local function bind(player, character)
	local h = character:WaitForChild("Humanoid", 10)
	if not h or player.Character ~= character then return end
	h:SetAttribute("SMCrouched", false)
	h.StateChanged:Connect(function(_, state)
		if player.Character ~= character then return end
		if state == Enum.HumanoidStateType.Seated or state == Enum.HumanoidStateType.Swimming or state == Enum.HumanoidStateType.Climbing or state == Enum.HumanoidStateType.Dead then
			h:SetAttribute("SMCrouched", false)
		end
	end)
end

local function setup(player)
	player.CharacterAdded:Connect(function(character) bind(player, character) end)
	if player.Character then task.spawn(bind, player, player.Character) end
end
Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(function(player) last[player] = nil end)
for _, player in ipairs(Players:GetPlayers()) do setup(player) end

remote.OnServerEvent:Connect(function(player, character, desired)
	if typeof(desired) ~= "boolean" or character ~= player.Character or not character then return end
	local now = os.clock()
	if now - (last[player] or -math.huge) < 0.15 then return end
	last[player] = now
	local h = character:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 or h.SeatPart or h:GetAttribute("SMRagdolled") then return end
	local state = h:GetState()
	if state ~= Enum.HumanoidStateType.Running and state ~= Enum.HumanoidStateType.Landed then return end
	h:SetAttribute("SMCrouched", desired)
end)
