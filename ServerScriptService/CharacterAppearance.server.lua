local Players = game:GetService("Players")

local function applyAppearance(player, character)
	local humanoid = character:WaitForChild("Humanoid")

	local success, avatar = pcall(function()
		return Players:GetHumanoidDescriptionFromUserIdAsync(player.UserId)
	end)

	if not success then
		warn("Failed to load avatar for " .. player.Name)
		return
	end

	local appearance = Instance.new("HumanoidDescription")

	-- Preserve personal identity
	appearance.HeadColor = avatar.HeadColor
	appearance.TorsoColor = avatar.TorsoColor
	appearance.LeftArmColor = avatar.LeftArmColor
	appearance.RightArmColor = avatar.RightArmColor
	appearance.LeftLegColor = avatar.LeftLegColor
	appearance.RightLegColor = avatar.RightLegColor

	appearance.Face = avatar.Face
	appearance.Head = avatar.Head
	appearance.MoodAnimation = avatar.MoodAnimation
	-- Include both rigid and layered hair, not just the legacy property.
	local hair = {}
	for _, accessory in ipairs(avatar:GetAccessories(true)) do
		print("[Appearance] Avatar accessory:", accessory.AssetId, accessory.AccessoryType, accessory.IsLayered)
		if accessory.AccessoryType == Enum.AccessoryType.Hair or accessory.AccessoryType == Enum.AccessoryType.Face or accessory.AccessoryType == Enum.AccessoryType.Eyebrow or accessory.AccessoryType == Enum.AccessoryType.Eyelash then
			table.insert(hair, accessory)
		end
	end
	appearance:SetAccessories(hair, true)

	print("[Appearance] UserId:", player.UserId, "Face:", avatar.Face, "Head:", avatar.Head, "Allowed accessory count:", #hair)
	if avatar.Face == 0 and avatar.Head ~= 0 then
		print("[Appearance] Custom head detected; preserving player head.")
	end

	-- Enforce classic blocky proportions
	appearance.HeightScale = 1
	appearance.WidthScale = 1
	appearance.DepthScale = 1
	appearance.HeadScale = 1
	appearance.BodyTypeScale = 0
	appearance.ProportionScale = 0

	-- Temporary starter outfit (catalog asset IDs, not texture IDs).
	appearance.Shirt = 6558603469
	appearance.Pants = 382537950
	appearance.GraphicTShirt = 0

	local applied, err = pcall(function()
		humanoid:ApplyDescriptionResetAsync(appearance)
	end)

	if applied then
		for _, accessory in ipairs(humanoid:GetAccessories()) do
			print("[Appearance] Applied accessory:", accessory.Name, accessory.AccessoryType)
		end
		print("Saint Mercer appearance loaded: " .. player.Name)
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
