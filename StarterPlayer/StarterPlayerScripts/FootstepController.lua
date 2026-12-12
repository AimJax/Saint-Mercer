local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local config = require(ReplicatedStorage:WaitForChild("FootstepConfig"))

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("SMFootstepEvent", 10)
local FootstepController = {}
local sessions = {}

function FootstepController.Prepare(character)
	if sessions[character] then return end
	local session = {sounds = {}, serials = {}, lastImpact = -math.huge}
	sessions[character] = session
	for _, name in ipairs({"LeftFoot", "RightFoot", "HumanoidRootPart"}) do
		local part = character:FindFirstChild("HumanoidRootPart")
		if part then
			local sound = Instance.new("Sound")
			sound.Name = "SMFootstep_" .. name
			sound.SoundId = config.SoundId
			sound.Volume = config.Volume
			sound.RollOffMinDistance = 4
			sound.RollOffMaxDistance = 45
			sound.Looped = false
			sound.Parent = part
			session.sounds[name] = sound
		end
	end
	local assets = {}
	for _, sound in pairs(session.sounds) do table.insert(assets, sound) end
	task.spawn(function()
		local ok, err = pcall(function()
			ContentProvider:PreloadAsync(assets)
		end)
		if not ok then warn("[Footstep] Preload failed:", err) end
		for name, sound in pairs(session.sounds) do
			if not sound.IsLoaded then warn("[Footstep] Sample not loaded:", name) end
		end
	end)
end

function FootstepController.Play(character, footName, impact, received)
	local session = sessions[character]
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not session or not humanoid or humanoid.Health <= 0 or humanoid.SeatPart then return end
	if not impact and not received then
		local state = humanoid:GetState()
		if state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping then return end
	elseif impact then
		if os.clock() - session.lastImpact < 0.2 then return end
		session.lastImpact = os.clock()
	end
	if not received and character == player.Character and remote then
		remote:FireServer(character, footName)
	end
	local sound = session.sounds[footName]
	if not sound or not sound.IsLoaded then
		if config.Debug then warn("[Footstep] Marker received but sample unavailable:", footName) end
		return
	end
	session.serials[footName] = (session.serials[footName] or 0) + 1
	local serial = session.serials[footName]
	sound:Stop()
	sound.TimePosition = 0
	sound:Play()
	task.delay(config.SampleDuration, function()
		if sessions[character] == session and session.serials[footName] == serial then sound:Stop() end
	end)
	if config.Debug then print("[Footstep] Played", footName, impact and "Impact" or "Step") end
end

function FootstepController.MuteDefault(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local connections = {}
	local function mute(object)
		if object.Name ~= "Running" and object.Name ~= "Landing" then return end
		if not object:IsA("Sound") and not object:IsA("AudioPlayer") then return end
		object.Volume = 0
		table.insert(connections, object:GetPropertyChangedSignal("Volume"):Connect(function()
			if object.Volume ~= 0 then object.Volume = 0 end
		end))
	end
	for _, object in ipairs(root:GetDescendants()) do mute(object) end
	table.insert(connections, root.DescendantAdded:Connect(mute))
	return {Disconnect = function()
		for _, connection in ipairs(connections) do connection:Disconnect() end
		local session = sessions[character]
		sessions[character] = nil
		if session then
			for _, sound in pairs(session.sounds) do sound:Destroy() end
		end
	end}
end

local observers = {}
local function detach(owner)
	local entry = observers[owner]
	if not entry then return end
	if entry.mute then entry.mute:Disconnect() end
	if entry.added then entry.added:Disconnect() end
	if entry.removing then entry.removing:Disconnect() end
	observers[owner] = nil
end

local function attach(owner)
	if owner == player or observers[owner] then return end
	local entry = {}
	observers[owner] = entry
	local function clear()
		if entry.mute then entry.mute:Disconnect(); entry.mute = nil end
		entry.character = nil
	end
	local function bind(character)
		clear()
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if not root or owner.Character ~= character or observers[owner] ~= entry then return end
		entry.character = character
		FootstepController.Prepare(character)
		entry.mute = FootstepController.MuteDefault(character)
	end
	entry.added = owner.CharacterAdded:Connect(bind)
	entry.removing = owner.CharacterRemoving:Connect(function(character)
		if entry.character == character then clear() end
	end)
	if owner.Character then task.spawn(bind, owner.Character) end
end

if remote then
	Players.PlayerAdded:Connect(attach)
	Players.PlayerRemoving:Connect(detach)
	for _, owner in ipairs(Players:GetPlayers()) do attach(owner) end
	remote.OnClientEvent:Connect(function(owner, character, foot)
		if owner == player or not owner or owner.Character ~= character then return end
		if not sessions[character] then return end
		FootstepController.Play(character, foot, foot == "HumanoidRootPart", true)
	end)
end

return FootstepController
