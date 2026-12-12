local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DamageService = require(script.Parent:WaitForChild("DamageService"))

local Ragdoll = require(script.Parent:WaitForChild("RagdollService"))
local records = {}
local MIN_DROP = 12
local MIN_SPEED = 65
local function reset(record)
	record.departure = nil
	record.peak = 0
	record.airSamples = 0
	record.airRagdoll = false
end

local function land(record, y)
	local drop = math.max(0, (record.departure or y) - y)
	local peak = record.peak
	local h = record.humanoid
	local airRagdoll = record.airRagdoll
	reset(record)
	if airRagdoll then Ragdoll.FinishAir(h, drop >= 60 and 6 or drop >= 40 and 4 or 2) end
	if drop < MIN_DROP or peak < MIN_SPEED then return end
	local amount = math.clamp(math.floor((peak * peak - MIN_SPEED * MIN_SPEED) / (2 * 196.2) * 2 + 0.5), 0, 100)
	if amount <= 0 then return end
	local dealt = DamageService.Apply(h, amount, "Fall")
	if dealt > 0 then
		h:SetAttribute("SMServerFallDamage", dealt)
		h:SetAttribute("SMServerFallDrop", math.round(drop))
		h:SetAttribute("SMServerFallSpeed", math.round(peak))
		if not airRagdoll and h.Health > 0 and drop >= 25 and peak >= 85 then
			Ragdoll.Activate(h, drop >= 60 and 6 or drop >= 40 and 4 or 2)
		end
	end
end

local function bind(player, character)
	local h = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not h or not root or player.Character ~= character or player.Parent ~= Players then return end
	h.MaxHealth = 100
	h.Health = 100
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {character}
	params.RespectCanCollide = true
	params.IgnoreWater = true
	records[player] = {character = character, humanoid = h, root = root, params = params, groundY = root.Position.Y, lastY = root.Position.Y, peak = 0, airSamples = 0}
end

local function setup(player)
	player.CharacterAdded:Connect(function(character) bind(player, character) end)
	player.CharacterRemoving:Connect(function(character)
		if records[player] and records[player].character == character then records[player] = nil end
	end)
	if player.Character then task.spawn(bind, player, player.Character) end
end
Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(function(player) records[player] = nil end)
for _, player in ipairs(Players:GetPlayers()) do setup(player) end

RunService.Heartbeat:Connect(function(dt)
	for player, record in pairs(records) do
		local h, root = record.humanoid, record.root
		if player.Character ~= record.character or not root.Parent or h.Health <= 0 then continue end
		local y = root.Position.Y
		local velocity = root.AssemblyLinearVelocity
		local state = h:GetState()
		local displacement = y - record.lastY
		record.lastY = y
		if (h:GetAttribute("SMRagdolled") == true and not record.airRagdoll) or h.SeatPart or state == Enum.HumanoidStateType.Swimming or state == Enum.HumanoidStateType.Climbing or root.Anchored or math.abs(displacement) > math.max(25, math.abs(velocity.Y) * dt + 12) then
			if record.airRagdoll then Ragdoll.FinishAir(h, 2) end
			reset(record)
			record.groundY = y
			continue
		end
		local distance = math.max(1, h.HipHeight + root.Size.Y * 0.5 + 0.65)
		local floor = workspace:Raycast(root.Position, Vector3.new(0, -distance, 0), record.params)
		local grounded = floor ~= nil and math.abs(velocity.Y) < 8
		if grounded then
			if record.departure and record.airSamples >= 2 then land(record, y) else reset(record) end
			record.groundY = y
		else
			if not record.departure then record.departure = record.groundY end
			record.airSamples += 1
			record.peak = math.max(record.peak, math.clamp(-velocity.Y, 0, 250))
			if not record.airRagdoll and y <= record.departure - 8 and velocity.Y <= -50 then
				local below = workspace:Raycast(root.Position, Vector3.new(0, -26, 0), record.params)
				if not below then
					record.airRagdoll = Ragdoll.BeginAir(h)
				end
			end
		end
	end
end)
