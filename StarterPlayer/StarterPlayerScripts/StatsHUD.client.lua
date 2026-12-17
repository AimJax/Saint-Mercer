local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent:WaitForChild("UITheme"))
local Input = require(script.Parent:WaitForChild("InputController"))
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "SMStats"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.Parent = player:WaitForChild("PlayerGui")

local track = Instance.new("Frame")
track.AnchorPoint = Vector2.new(0, 0.5)
track.Size = UDim2.fromOffset(9, 112)
track.BackgroundColor3 = Theme.Panel
track.BackgroundTransparency = 1
track.BorderSizePixel = 0
track.ClipsDescendants = true
track.Parent = gui

local fill = Instance.new("Frame")
fill.AnchorPoint = Vector2.new(0, 1)
fill.Position = UDim2.fromScale(0, 1)
fill.Size = UDim2.fromScale(1, 1)
fill.BackgroundColor3 = Theme.Stamina
fill.BackgroundTransparency = 1
fill.BorderSizePixel = 0
fill.Parent = track

local healthTrack = track:Clone()
healthTrack.Name = "Health"
healthTrack.Parent = gui
local healthFill = healthTrack:FindFirstChildOfClass("Frame")
healthFill.BackgroundColor3 = Theme.Health
local armorTrack=track:Clone()
armorTrack.Name="Armor"
armorTrack.Parent=gui
local armorFill=armorTrack:FindFirstChildOfClass("Frame")
armorFill.BackgroundColor3=Theme.Armor
local armorSizeTween,armorFadeTween,armorTrackTween
local armorShown=false
local lastArmorRatio,lastArmorSerial,lastArmorCount
local armorUntil=0
local armorTimer=0
local healthSizeTween, healthFadeTween, healthTrackTween
local healthShown = false
local lastHealthRatio
local humanoid
local connections = {}
local sizeTween, fadeTween, trackTween
local shown = false
for _,v in {track,fill,healthTrack,healthFill,armorTrack,armorFill} do Theme.round(v,5) end
local function layout()
	healthTrack.Position = UDim2.new(0, 14, Input.IsTouch() and 0.36 or 0.65, 0)
	track.Position = UDim2.new(0, 28, Input.IsTouch() and 0.36 or 0.65, 0)
	track.Size = UDim2.fromOffset(Input.IsTouch() and 8 or 9, Input.IsTouch() and 82 or 112)
	healthTrack.Size = track.Size
	armorTrack.Size=track.Size
	armorTrack.Position=UDim2.new(0,42,Input.IsTouch() and 0.36 or 0.65,0)
	for i,v in {healthTrack,track,armorTrack} do
		v.Rotation=Input.IsTouch() and 0 or 90
		if not Input.IsTouch() then
			v.Size=UDim2.fromOffset(7,128)
			v.Position=UDim2.new(0,84,1,-64-(i-1)*12)
		end
	end
end

local function refreshArmor()
	local capacity,count,ratio,serial=string.match(player:GetAttribute("SMArmorHUD") or "", "^(%d+)|(%d+)|([%d.]+)|(%d+)$")
	capacity,count,ratio,serial=tonumber(capacity) or 0,tonumber(count) or 0,tonumber(ratio) or 0,tonumber(serial) or 0
	ratio=math.clamp(ratio,0,1)
	local previous=lastArmorRatio
	local changed=serial~=lastArmorSerial or count~=lastArmorCount
	if count==0 then
		armorUntil=0
		armorTimer+=1
	elseif changed or (previous and previous<1 and ratio>=1) then
		armorUntil=os.clock()+3
		armorTimer+=1
		local token=armorTimer
		task.delay(3.05,function()
			if token==armorTimer then refreshArmor() end
		end)
	end
	lastArmorSerial,lastArmorCount=serial,count
	if previous~=ratio then
		lastArmorRatio=ratio
		if armorSizeTween then armorSizeTween:Cancel() end
		armorSizeTween=TweenService:Create(armorFill,TweenInfo.new(.15),{Size=UDim2.fromScale(1,ratio)})
		armorSizeTween:Play()
	end
	local visible=humanoid~=nil and humanoid.Health>0 and capacity>0 and count>0 and (ratio<1 or os.clock()<armorUntil) and not Input.IsWardrobeOpen() and not Input.IsInventoryOpen()
	if visible~=armorShown then
		armorShown=visible
		if armorFadeTween then armorFadeTween:Cancel() end
		if armorTrackTween then armorTrackTween:Cancel() end
		armorFadeTween=TweenService:Create(armorFill,TweenInfo.new(.25),{BackgroundTransparency=visible and .15 or 1})
		armorTrackTween=TweenService:Create(armorTrack,TweenInfo.new(.25),{BackgroundTransparency=visible and .18 or 1})
		armorFadeTween:Play();armorTrackTween:Play()
	end
end
local function refresh()
	refreshArmor()
	local ratio = humanoid and math.clamp(humanoid.Health / math.max(1, humanoid.MaxHealth), 0, 1) or 1
	local healthVisible = humanoid ~= nil and ratio < 1 and ratio > 0 and not Input.IsWardrobeOpen() and not Input.IsInventoryOpen()
	if ratio ~= lastHealthRatio then
		lastHealthRatio = ratio
		if healthSizeTween then healthSizeTween:Cancel() end
		healthSizeTween = TweenService:Create(healthFill, TweenInfo.new(0.15), {Size = UDim2.fromScale(1, ratio)})
		healthSizeTween:Play()
	end
	if healthVisible ~= healthShown then
		healthShown = healthVisible
		if healthFadeTween then healthFadeTween:Cancel() end
		if healthTrackTween then healthTrackTween:Cancel() end
		healthFadeTween = TweenService:Create(healthFill, TweenInfo.new(0.25), {BackgroundTransparency = healthVisible and 0.15 or 1})
		healthTrackTween = TweenService:Create(healthTrack, TweenInfo.new(0.25), {BackgroundTransparency = healthVisible and 0.18 or 1})
		healthFadeTween:Play()
		healthTrackTween:Play()
	end
	local value = humanoid and humanoid:GetAttribute("SMStamina") or 100
	local exhausted = humanoid and humanoid:GetAttribute("SMExhausted") == true
	local visible = humanoid ~= nil and humanoid.Health > 0 and value < 100 and not Input.IsWardrobeOpen() and not Input.IsInventoryOpen()
	if sizeTween then sizeTween:Cancel() end
	sizeTween = TweenService:Create(fill, TweenInfo.new(0.12, Enum.EasingStyle.Linear), {Size = UDim2.fromScale(1, math.clamp(value / 100, 0, 1))})
	sizeTween:Play()
	fill.BackgroundColor3 = exhausted and Theme.Danger or value <= 25 and Theme.Active or Theme.Stamina
	if visible ~= shown then
		shown = visible
		if fadeTween then fadeTween:Cancel() end
		if trackTween then trackTween:Cancel() end
		fadeTween = TweenService:Create(fill, TweenInfo.new(0.25), {BackgroundTransparency = visible and 0.15 or 1})
		trackTween = TweenService:Create(track, TweenInfo.new(0.25), {BackgroundTransparency = visible and 0.18 or 1})
		fadeTween:Play()
		trackTween:Play()
	end
end

local function clear()
	for _, connection in ipairs(connections) do connection:Disconnect() end
	table.clear(connections)
	humanoid = nil
	refresh()
end

local function bind(character)
	clear()
	local h = character:WaitForChild("Humanoid", 10)
	if not h or player.Character ~= character then return end
	humanoid = h
	for _, name in ipairs({"SMStamina", "SMExhausted"}) do
		table.insert(connections, h:GetAttributeChangedSignal(name):Connect(refresh))
	end
	table.insert(connections, h.HealthChanged:Connect(refresh))
	table.insert(connections, h:GetPropertyChangedSignal("MaxHealth"):Connect(refresh))
	table.insert(connections, h.Died:Connect(refresh))
	refresh()
end

local playerGui = player:WaitForChild("PlayerGui")
game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
local wardrobeConnection
local function bindWardrobe()
	if wardrobeConnection then wardrobeConnection:Disconnect(); wardrobeConnection = nil end
	local wardrobe = playerGui:FindFirstChild("SMInventoryUI")
	if wardrobe and wardrobe:IsA("ScreenGui") then
		wardrobeConnection = wardrobe:GetPropertyChangedSignal("Enabled"):Connect(refresh)
	end
	refresh()
end
playerGui.ChildAdded:Connect(function(child) if child.Name == "SMInventoryUI" then bindWardrobe() end end)
playerGui.ChildRemoved:Connect(function(child) if child.Name == "SMInventoryUI" then bindWardrobe() end end)
player:GetAttributeChangedSignal("SMArmorHUD"):Connect(refreshArmor)
Input.Changed:Connect(layout)
player.CharacterAdded:Connect(bind)
player.CharacterRemoving:Connect(clear)
layout()
bindWardrobe()
if player.Character then task.spawn(bind, player.Character) end
