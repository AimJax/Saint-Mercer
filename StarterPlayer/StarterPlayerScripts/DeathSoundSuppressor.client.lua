local Players = game:GetService("Players")
local watched = {}

local function clear(player)
	local entry = watched[player]
	if not entry then return end
	for _, connection in ipairs(entry.characterConnections) do connection:Disconnect() end
	for _, connection in ipairs(entry.playerConnections) do connection:Disconnect() end
	watched[player] = nil
end

local function setup(player)
	if watched[player] then return end
	local entry = {characterConnections = {}, playerConnections = {}}
	watched[player] = entry
	local function unbind()
		for _, connection in ipairs(entry.characterConnections) do connection:Disconnect() end
		table.clear(entry.characterConnections)
	end
	local function bind(character)
		if player.Character ~= character or watched[player] ~= entry then return end
		unbind()
		local function mute(object)
			if object.Name ~= "Died" then return end
			if not object:IsA("Sound") and not object:IsA("AudioPlayer") then return end
			object.Volume = 0
			table.insert(entry.characterConnections, object:GetPropertyChangedSignal("Volume"):Connect(function()
				if object.Volume ~= 0 then object.Volume = 0 end
			end))
		end
		table.insert(entry.characterConnections, character.DescendantAdded:Connect(mute))
		for _, object in ipairs(character:GetDescendants()) do mute(object) end
	end
	table.insert(entry.playerConnections, player.CharacterAdded:Connect(bind))
	table.insert(entry.playerConnections, player.CharacterRemoving:Connect(unbind))
	if player.Character then bind(player.Character) end
end

Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(clear)
for _, player in ipairs(Players:GetPlayers()) do setup(player) end
