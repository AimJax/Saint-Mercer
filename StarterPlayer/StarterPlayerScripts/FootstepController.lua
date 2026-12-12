local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local config = require(ReplicatedStorage:WaitForChild("FootstepConfig"))
local library = require(ReplicatedStorage:WaitForChild("FootstepSounds"))
local SurfaceDetector = require(script.Parent:WaitForChild("SurfaceDetector"))
local player = Players.LocalPlayer
local deviceGain = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and 2.5 or 1
local remote = ReplicatedStorage:WaitForChild("SMFootstepEvent", 10)
local FootstepController = {}
local sessions = {}
local remoteVoices = {}
local active = {}
local banks = {}
local random = Random.new()
local MAX_REMOTE_VOICES = 12
local MAX_COPIES_PER_SAMPLE = 3
local storage = Instance.new("Folder")
storage.Name = "SMFootstepPool"
storage.Parent = SoundService

-- QA counters share the production voice lifecycle, including local preemption.
local pooled, voices = 0, 0
local measurement
local function forgetRemote(sound)
	if remoteVoices[sound] then
		voices -= 1
		remoteVoices[sound] = nil
	end
end

function FootstepController.BeginMeasurement()
	measurement = {peakPool = pooled, peakVoices = voices, allocations = 0}
end

function FootstepController.EndMeasurement()
	local result = measurement
	measurement = nil
	if not result then return end
	result.pool, result.voices, result.loaded = pooled, voices, 0
	for _, bank in banks do
		for _, sound in bank do
			if sound.Parent and sound.IsLoaded then
				result.loaded += 1
				break
			end
		end
	end
	return result
end

local aliases = {
	Asphalt = "Concrete", Pavement = "Concrete", Brick = "Concrete",
	Ground = "Dirt", LeafyGrass = "Grass", Pebble = "Gravel",
	Sandstone = "Sand", WoodPlanks = "WoodDeck", CorrodedMetal = "Metal",
	DiamondPlate = "MetalGrate", Slate = "Rock", Cobblestone = "Rock",
	Basalt = "Rock", Granite = "Rock", Limestone = "Rock",
	Marble = "Tile", CeramicTiles = "Tile", Ice = "HardSnow",
	Glacier = "HardSnow", Fabric = "Carpet",
}

local function release(sound)
	local info = active[sound]
	if not info then return end
	active[sound] = nil
	forgetRemote(sound)
	if info.session.voices[info.foot] == sound then
		info.session.voices[info.foot] = nil
	end
	sound:Stop()
	if sound.Parent then sound.Parent = storage end
end

local function createVoice(id)
	local sound = Instance.new("Sound")
	pooled += 1
	if measurement then
		measurement.allocations += 1
		measurement.peakPool = math.max(measurement.peakPool, pooled)
	end
	sound.Name = "SMFootstep"
	sound.SoundId = id
	sound.Volume = config.Volume
	sound.RollOffMinDistance = 4
	sound.RollOffMaxDistance = 45
	sound.Looped = false
	sound.Parent = storage
	sound.Ended:Connect(function()
		release(sound)
	end)
	sound.Destroying:Connect(function()
		local info = active[sound]
		if info and info.session.voices[info.foot] == sound then
			info.session.voices[info.foot] = nil
		end
		active[sound] = nil
		forgetRemote(sound)
		pooled -= 1
	end)
	local bank = banks[id]
	if not bank then bank = {}; banks[id] = bank end
	table.insert(bank, sound)
	return sound
end

local function preload()
	local batch = {}
	local seen = {}
	local function addGroup(group)
		for _, samples in pairs(group) do
			for _, id in ipairs(samples) do
				if not seen[id] then
					seen[id] = true
					table.insert(batch, createVoice(id))
				end
			end
		end
	end
	addGroup(library.Concrete)
	for name, group in pairs(library) do
		if name ~= "Concrete" then addGroup(group) end
	end
	task.spawn(function()
		local loaded = 0
		for first = 1, #batch, 16 do
			local chunk = {}
			for i = first, math.min(first + 15, #batch) do
				table.insert(chunk, batch[i])
			end
			local ok, err = pcall(function() ContentProvider:PreloadAsync(chunk) end)
			if not ok then warn("[Footstep] Preload failed:", err) end
			for _, sound in ipairs(chunk) do
				if sound.IsLoaded then loaded += 1 end
			end
			task.wait()
		end
		print("[Footstep] Library ready:", loaded, "/", #batch)
	end)
end
preload()

local function idleVoice(id)
	local bank = banks[id]
	if not bank then return nil end
	for i = #bank, 1, -1 do
		local sound = bank[i]
		if not sound.Parent then
			table.remove(bank, i)
		elseif not active[sound] and sound.IsLoaded then
			return sound
		end
	end
	if #bank < MAX_COPIES_PER_SAMPLE then
		local sound = createVoice(id)
		if sound.IsLoaded then return sound end
	end
	return nil
end

local function selectVoice(samples, lastSample, localPlayer)
	local choices = table.clone(samples)
	if #choices > 2 and lastSample then
		local index = table.find(choices, lastSample)
		if index then table.remove(choices, index) end
	end
	while #choices > 0 do
		local index = random:NextInteger(1, #choices)
		local id = table.remove(choices, index)
		local sound = idleVoice(id)
		if sound then return sound end
	end
	if localPlayer then
		for _, id in ipairs(samples) do
			for _, sound in ipairs(banks[id] or {}) do
				if remoteVoices[sound] and sound.Parent and sound.IsLoaded then
					release(sound)
					return sound
				end
			end
		end
	end
	return nil
end

function FootstepController.Prepare(character)
	if sessions[character] then return end
	if not character:FindFirstChild("HumanoidRootPart") then return end
	sessions[character] = {voices = {}, lastImpact = -math.huge, lastSample = nil}
end

function FootstepController.Play(character, footName, impact, received, impactSpeed)
	local session = sessions[character]
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not session or not root or not humanoid or humanoid.Health <= 0 or humanoid.SeatPart then return end
	if not impact and not received then
		local state = humanoid:GetState()
		if state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping then return end
	elseif impact then
		if typeof(impactSpeed) ~= "number" or impactSpeed ~= impactSpeed then impactSpeed = 40 end
		impactSpeed = math.clamp(impactSpeed, 0, 160)
		if impactSpeed < 12 then return end
		if os.clock() - session.lastImpact < 0.2 then return end
		session.lastImpact = os.clock()
	end
	if not received and character == player.Character and remote then
		remote:FireServer(character, footName, impact and impactSpeed or nil)
	end

	local crouched = not impact and humanoid:GetAttribute("SMCrouched") == true
	local weakest
	if received then
		local listener = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not listener then return end
		local distance = (listener.Position - root.Position).Magnitude
		if distance > (crouched and 12 or 45) then return "distance" end
		local count, weakestScore = 0, -math.huge
		for voice, info in pairs(remoteVoices) do
			if voice.Parent and voice ~= session.voices[footName] then
				count += 1
				local score = (listener.Position - voice.Parent.Position).Magnitude * (info.impact and 0.7 or 1)
				if score > weakestScore then weakest, weakestScore = voice, score end
			end
		end
		if count >= MAX_REMOTE_VOICES then
			local score = distance * (impact and 0.7 or 1)
			if not weakest or score >= weakestScore then return "priority" end
		else
			weakest = nil
		end
	end

	local previous = session.voices[footName]
	if previous then release(previous) end
	local surface = SurfaceDetector.Detect(character, footName, impact)
	local group = library[aliases[surface] or surface] or library.Concrete
	local velocity = root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local action = impact and "Land" or (speed >= 10 and "Run" or "Walk")
	local samples = group[action] or (impact and impactSpeed >= 55 and group.Run) or group.Walk
	local sound = selectVoice(samples, session.lastSample, not received)
	if not sound then return "unavailable" end
	if weakest then release(weakest) end
	session.lastSample = sound.SoundId
	session.voices[footName] = sound
	active[sound] = {session = session, foot = footName}
	if received then
		remoteVoices[sound] = {impact = impact}
		voices += 1
		if measurement then measurement.peakVoices = math.max(measurement.peakVoices, voices) end
	end
	sound.Parent = root
	sound.RollOffMaxDistance = crouched and 12 or 45
	local intensity = impact and (0.35 + 1.45 * math.clamp((impactSpeed - 12) / 68, 0, 1)) or (speed >= 18 and 1.05 or speed >= 10 and 0.85 or 0.65)
	if crouched then intensity *= 0.3 end
	local gain = (config.SampleGain and config.SampleGain[sound.SoundId]) or 1
	sound.Volume = math.clamp(config.Volume * deviceGain * gain * intensity * random:NextNumber(0.92, 1.08), 0, 1)
	sound.PlaybackSpeed = random:NextNumber(0.95, 1.05)
	sound.TimePosition = 0
	sound:Play()
	if config.Debug and not received then print("[Footstep]", surface, action, sound.SoundId) end
	return "played"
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
			for _, sound in pairs(table.clone(session.voices)) do
				release(sound)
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
				FootstepController.Play(character, foot, foot == "HumanoidRootPart", true, event[4])
			end
		end
	end)
end

return FootstepController
