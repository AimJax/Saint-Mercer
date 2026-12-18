local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local records = {}
local connections = {}
local config = require(game.ReplicatedStorage:WaitForChild("MeleeConfig"))
local regen = config.Regen
local JUMP_COST = 12
local RECOVERY_THRESHOLD = 25
local INTERVAL = 0.1

local function publish(record)
	local h = record.humanoid
	local value = math.floor(record.value + 0.5)
	if h:GetAttribute("SMStamina") ~= value then h:SetAttribute("SMStamina", value) end
	if h:GetAttribute("SMExhausted") ~= record.exhausted then h:SetAttribute("SMExhausted", record.exhausted) end
end

local function clear(player)
	local record = records[player]
	if record and record.connection then record.connection:Disconnect() end
	records[player] = nil
end

local function bind(player, character)
	local h = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not h or not root or player.Character ~= character or player.Parent ~= Players then return end
	clear(player)
	local record = {character = character, humanoid = h, root = root, value = 100, exhausted = false, lastJump = -math.huge}
	records[player] = record
	publish(record)
	record.connection = h.StateChanged:Connect(function(_, state)
		if records[player] ~= record or h.Health <= 0 then return end
		if state == Enum.HumanoidStateType.Jumping then
			local now = os.clock()
			if now - record.lastJump < 0.3 then return end
			record.lastJump = now
			record.rest = now + config.Rest
			record.stanceUntil = nil
			record.value = math.max(0, record.value - JUMP_COST)
			if record.value <= 0 then record.exhausted = true end
			publish(record)
		end
	end)
end

local function setup(player)
	connections[player] = {
		player.CharacterAdded:Connect(function(character) bind(player, character) end),
		player.CharacterRemoving:Connect(function(character)
			if records[player] and records[player].character == character then clear(player) end
		end)
	}
	if player.Character then task.spawn(bind, player, player.Character) end
end

Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(function(player)
	clear(player)
	for _, connection in ipairs(connections[player] or {}) do connection:Disconnect() end
	connections[player] = nil
end)
for _, player in ipairs(Players:GetPlayers()) do setup(player) end

-- Atomic server-only access to the same ledger as jumping and sprinting.
local spend=Instance.new("BindableFunction")
spend.Name="SpendMelee"
spend.OnInvoke=function(player,cost,attackDuration)
	local record=records[player]
	if not record or record.character~=player.Character or record.exhausted then return false end
	if record.value<cost then
		record.exhausted=true
		publish(record)
		return false
	end
	record.value-=cost
	local now=os.clock()
	-- A buffered swing may start slightly later. Never recover during it.
	record.rest=math.max(record.rest or 0,now+math.max(config.Rest,attackDuration or 0))
	if attackDuration then record.stanceUntil=now+attackDuration+config.Ready end
	if record.value<=0 then record.exhausted=true end
	publish(record)
	return true
end
spend.Parent=script
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < INTERVAL then return end
	local step = math.min(elapsed, 0.5)
	local now = os.clock()
	elapsed = 0
	for player, record in pairs(records) do
		local h, root = record.humanoid, record.root
		if player.Character == record.character and h.Health > 0 and root.Parent then
			local state = h:GetState()
			local velocity = root.AssemblyLinearVelocity
			local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
			local grounded = h.FloorMaterial ~= Enum.Material.Air or state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.Landed
			-- Credit only the fraction of this tick after the recovery delay.
			local seconds = math.clamp(now - (record.rest or 0), 0, step)
			if h.SeatPart then
				record.stanceUntil = nil
				record.value = math.min(100, record.value + regen.Seated * seconds)
			elseif grounded and state ~= Enum.HumanoidStateType.Jumping and state ~= Enum.HumanoidStateType.Freefall and state ~= Enum.HumanoidStateType.Swimming and state ~= Enum.HumanoidStateType.Climbing then
				if speed >= 16 then
					record.value = math.max(0, record.value - config.SprintDrain * step)
					record.rest = now + config.Rest
					record.stanceUntil = nil
					if record.value <= 0 then record.exhausted = true end
				elseif seconds > 0 then
					if record.stanceUntil and (now >= record.stanceUntil or speed > config.Walk + 2
						or (player:GetAttribute("SMHeldId") or "") ~= "" or h:GetAttribute("SMCrouched") or h:GetAttribute("SMProne")) then
						record.stanceUntil = nil
					end
					local combat = h:GetAttribute("SMGuard") or record.stanceUntil
					local rate = combat and regen.Combat or speed < 1 and regen.Idle or speed <= 8 and regen.Walk or regen.Jog
					record.value = math.min(100, record.value + rate * seconds)
				end
			end
			if record.exhausted and record.value >= RECOVERY_THRESHOLD then record.exhausted = false end
			publish(record)
		end
	end
end)
