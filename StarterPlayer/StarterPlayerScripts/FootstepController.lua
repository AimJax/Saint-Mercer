local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local config = require(ReplicatedStorage:WaitForChild("FootstepConfig"))

local FootstepController = {}
local random = Random.new()

function FootstepController.Play(character, footName, impact)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	local foot = character:FindFirstChild(footName) or root
	if not humanoid or not root or not foot or humanoid.Health <= 0 then return end
	if humanoid.FloorMaterial == Enum.Material.Air or humanoid.SeatPart then return end

	local velocity = root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	if not impact and speed < 1 then return end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {character}
	params.RespectCanCollide = true
	local hit = workspace:Raycast(foot.Position + Vector3.new(0, 0.5, 0), Vector3.new(0, -3, 0), params)
	local material = hit and hit.Material or humanoid.FloorMaterial
	local surface = config.Materials[material] or "Concrete"
	local ids = config[surface]
	local sound = Instance.new("Sound")
	sound.Name = "SMFootstep"
	sound.SoundId = "rbxassetid://" .. ids[random:NextInteger(1, #ids)]
	sound.Volume = impact and 0.65 or math.clamp(0.23 + speed / 55, 0.25, 0.65)
	sound.PlaybackSpeed = random:NextNumber(0.92, 1.08) * (impact and 0.85 or 1)
	sound.RollOffMinDistance = 4
	sound.RollOffMaxDistance = 45
	sound.Looped = false
	sound.Parent = foot
	sound.Ended:Once(function() sound:Destroy() end)
	Debris:AddItem(sound, 5)
	sound:Play()
	if config.Debug then
		print("[Footstep]", footName, surface, impact and "Impact" or "Step")
	end
end

function FootstepController.MuteDefault(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local function mute(object)
		if object.Name ~= "Running" and object.Name ~= "Landing" then return end
		if not object:IsA("Sound") and not object:IsA("AudioPlayer") then return end
		object.Volume = 0
		object:GetPropertyChangedSignal("Volume"):Connect(function()
			if object.Volume ~= 0 then object.Volume = 0 end
		end)
	end
	for _, object in ipairs(root:GetDescendants()) do mute(object) end
	return root.DescendantAdded:Connect(mute)
end

return FootstepController
