local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local config = require(ReplicatedStorage:WaitForChild("FootstepConfig"))
local library = require(ReplicatedStorage:WaitForChild("FootstepSounds"))

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("SMFootstepEvent", 10)
local FootstepController = {}
local sessions = {}
local remoteVoices = {}
local MAX_REMOTE_VOICES = 12
local WALK_SAMPLES = library.Concrete.Walk
local RUN_SAMPLES = library.Concrete.Run
local TEST_SAMPLES = table.clone(WALK_SAMPLES)
for _, id in ipairs(RUN_SAMPLES) do
	table.insert(TEST_SAMPLES, id)
end
local random = Random.new()

function FootstepController.Prepare(character)
	if sessions[character] then return end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local session = {sounds = {}, lastImpact = -math.huge, lastIndex = nil}
	sessions[character] = session
	local batch = {}
	for _, name in ipairs({"LeftFoot", "RightFoot", "HumanoidRootPart"}) do
		local bank = {}
		session.sounds[name] = bank
		for index, id in ipairs(TEST_SAMPLES) do
			local sound = Instance.new("Sound")
			sound.Name = "SMFootstep_" .. name .. "_" .. index
			sound.SoundId = id
			sound.Volume = config.Volume
			sound.RollOffMinDistance = 4
			sound.RollOffMaxDistance = 45
			sound.Looped = false
			sound.Parent = root
			bank[index] = sound
			table.insert(batch, sound)
		end
	end
	task.spawn(function()
		local ok, err = pcall(function() ContentProvider:PreloadAsync(batch) end)
		if sessions[character] ~= session then return end
		if not ok then warn("[Footstep test] Preload failed:", err) end
		if character == player.Character then
			local loaded = 0
			for _, sound in ipairs(batch) do
				if sound.IsLoaded then loaded += 1 end
			end
			print("[Footstep test] Ready:", loaded, "/", #batch, "emitters")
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
	local bank = session.sounds[footName]
	if not bank then return end
	local root = character:FindFirstChild("HumanoidRootPart")
	local velocity = root and root.AssemblyLinearVelocity or Vector3.zero
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local running = not impact and speed >= 10
	local first = running and (#WALK_SAMPLES + 1) or 1
	local last = running and #TEST_SAMPLES or #WALK_SAMPLES
	local available = {}
	for index = first, last do
		local candidate = bank[index]
		if candidate and candidate.Parent and candidate.IsLoaded then
			table.insert(available, index)
		end
	end
	if #available > 2 then
		for i, index in ipairs(available) do
			if index == session.lastIndex then
				table.remove(available, i)
				break
			end
		end
	end
	if #available == 0 then return end
	local index = available[random:NextInteger(1, #available)]
	local sound = bank[index]
	if not sound or not sound.Parent or not sound.IsLoaded then
		if config.Debug then warn("[Footstep] Marker received but sample unavailable:", footName) end
		return
	end
	if received then
		local listener = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local emitter = sound.Parent
		if not listener or not emitter or not emitter:IsA("BasePart") then return end
		local distance = (listener.Position - emitter.Position).Magnitude
		if distance > 45 then return end
		local count, weakest, weakestScore = 0, nil, -math.huge
		for voice, info in pairs(remoteVoices) do
			if not voice.Parent or (not voice.IsPlaying and os.clock() - info.started > 0.5) then
				remoteVoices[voice] = nil
			elseif voice ~= sound then
				count += 1
				local score = (listener.Position - voice.Parent.Position).Magnitude * (info.impact and 0.7 or 1)
				if score > weakestScore then weakest, weakestScore = voice, score end
			end
		end
		local score = distance * (impact and 0.7 or 1)
		if count >= MAX_REMOTE_VOICES then
			if not weakest or score >= weakestScore then return end
			weakest:Stop()
			remoteVoices[weakest] = nil
		end
		remoteVoices[sound] = {impact = impact, started = os.clock()}
	end
	for _, previous in ipairs(bank) do
		if previous ~= sound then
			previous:Stop()
			remoteVoices[previous] = nil
		end
	end
	session.lastIndex = index
	sound:Stop()
	local intensity = impact and 1.15 or (speed >= 18 and 1.05 or speed >= 10 and 0.85 or 0.65)
	sound.Volume = math.clamp(config.Volume * intensity * random:NextNumber(0.92, 1.08), 0, 1)
	sound.PlaybackSpeed = random:NextNumber(0.95, 1.05)
	sound.TimePosition = 0
	sound:Play()
	if character == player.Character and not received then
		local action = running and "Run" or "Walk"
		print("[Footstep test]", footName, action, sound.SoundId, "duration", string.format("%.3f", sound.TimeLength))
	end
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
			for _, bank in pairs(session.sounds) do
				for _, sound in ipairs(bank) do remoteVoices[sound] = nil; sound:Destroy() end
			end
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
		if owner.Character ~= character or observers[owner] ~= entry then return end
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
	remote.OnClientEvent:Connect(function(batch)
		for _, event in ipairs(batch) do
			local owner, character, foot = event[1], event[2], event[3]
			if owner and owner ~= player and owner.Character == character and sessions[character] then
				FootstepController.Play(character, foot, foot == "HumanoidRootPart", true)
			end
		end
	end)
end

return FootstepController
