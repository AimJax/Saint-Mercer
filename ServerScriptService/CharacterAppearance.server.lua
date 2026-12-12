local Players = game:GetService("Players")
local ClothingService = require(script.Parent:WaitForChild("ClothingService"))

local function applyAppearance(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or player.Parent ~= Players or player.Character ~= character then return end
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = 2.2

	local success, avatar = pcall(function()
		return Players:GetHumanoidDescriptionFromUserIdAsync(player.UserId)
	end)

	if not success then
		warn("Failed to load avatar for " .. player.Name)
		return
	end

	if player.Parent ~= Players or player.Character ~= character or humanoid.Health <= 0 then
		avatar:Destroy()
		return
	end

	local appearance = Instance.new("HumanoidDescription")

	appearance.HeadColor = avatar.HeadColor
	appearance.TorsoColor = avatar.TorsoColor
	appearance.LeftArmColor = avatar.LeftArmColor
	appearance.RightArmColor = avatar.RightArmColor
	appearance.LeftLegColor = avatar.LeftLegColor
	appearance.RightLegColor = avatar.RightLegColor

	appearance.Face = avatar.Face
	appearance.Head = avatar.Head
	appearance.MoodAnimation = avatar.MoodAnimation
	local hair = {}
	for _, accessory in ipairs(avatar:GetAccessories(true)) do
		if accessory.AccessoryType == Enum.AccessoryType.Hair or accessory.AccessoryType == Enum.AccessoryType.Face or accessory.AccessoryType == Enum.AccessoryType.Eyebrow or accessory.AccessoryType == Enum.AccessoryType.Eyelash then
			table.insert(hair, accessory)
		end
	end
	appearance:SetAccessories(hair, true)

	avatar:Destroy()

	appearance.HeightScale = 1
	appearance.WidthScale = 1
	appearance.DepthScale = 1
	appearance.HeadScale = 1
	appearance.BodyTypeScale = 0
	appearance.ProportionScale = 0

	ClothingService.FillDescription(player, appearance)
	appearance.GraphicTShirt = 0

	local applied, err = pcall(function()
		humanoid:ApplyDescriptionResetAsync(appearance)
	end)

	appearance:Destroy()
	if applied then
		if player.Parent == Players and player.Character == character and humanoid.Health > 0 then
			ClothingService.MarkReady(player, character)
		end
	else
		warn("Appearance failed: " .. tostring(err))
	end
end

local function setupPlayer(player)
	player.CharacterAdded:Connect(function(character)
		applyAppearance(player, character)
	end)

	if player.Character then
		task.spawn(applyAppearance, player, player.Character)
	end
end

Players.PlayerAdded:Connect(setupPlayer)

for _, player in Players:GetPlayers() do
	setupPlayer(player)
end
