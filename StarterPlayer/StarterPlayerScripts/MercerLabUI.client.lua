local run=game:GetService("RunService")
if not run:IsStudio() or game.PlaceId~=133351465612805 then return end
local rs=game.ReplicatedStorage
local remote=rs:WaitForChild("MercerLab")
local player=game.Players.LocalPlayer
local gui=Instance.new("ScreenGui")
gui.Name="MercerLabUI" gui.ResetOnSpawn=false gui.DisplayOrder=4 gui.Parent=player.PlayerGui
local panel=Instance.new("Frame")
panel.Size=UDim2.fromOffset(292,184)
panel.Position=UDim2.new(0,10,.5,-92)
local scale=Instance.new("UIScale",panel)
local function resize() scale.Scale=math.clamp(gui.AbsoluteSize.X/990,.57,1) end
resize()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
panel.BorderSizePixel=0 panel.BackgroundColor3=Color3.fromRGB(25,30,31)
panel.BackgroundTransparency=.14 panel.Parent=gui panel.Visible=false
local function text(parent,pos,size,button)
	local o=Instance.new(button and "TextButton" or "TextLabel")
	o.Position=pos o.Size=size o.BackgroundTransparency=button and .14 or 1
	o.BackgroundColor3=Color3.fromRGB(62,74,69)
	o.TextColor3=Color3.fromRGB(230,235,224) o.Font=Enum.Font.GothamMedium o.TextSize=12
	o.Text="" o.BorderSizePixel=0 o.Parent=parent return o
end
local title=text(panel,UDim2.fromOffset(4,4),UDim2.fromOffset(284,22))
local status=text(panel,UDim2.fromOffset(4,124),UDim2.fromOffset(284,52))
status.TextWrapped=true
local boxes,lines=false,false
local visuals={}
local function clear()
	for _,v in visuals do v:Destroy() end
	table.clear(visuals)
end
local preview=require(script.Parent.CombatFeedback).indicator(panel,UDim2.new(.5,0,1,48))
local cues={"Hit","Armor","Break","Head","Down","Elimination"}
local cue=0
local function act(key)
	if key=="Boxes" then boxes=not boxes clear()
	elseif key=="Trace" then lines=not lines status.Text=lines and "Trajectories on" or "Trajectories off"
	elseif key=="Cue" then
		cue=cue%#cues+1
		status.Text="PREVIEW  /  "..cues[cue]
		preview(cues[cue])
	else remote:FireServer(key) end
end
local keys={Enum.KeyCode.H,Enum.KeyCode.N,Enum.KeyCode.K,Enum.KeyCode.B,Enum.KeyCode.U,Enum.KeyCode.G,Enum.KeyCode.V,Enum.KeyCode.P,Enum.KeyCode.Y}
local actions={"Move","Range","Pose","Cover","Reset","Clear","Boxes","Trace","Cue"}
for i,name in actions do
	local b=text(panel,UDim2.fromOffset(6+(i-1)%3*94,29+math.floor((i-1)/3)*31),UDim2.fromOffset(90,27),true)
	b.Text=name.."  "..keys[i].Name
	b.Activated:Connect(function() act(name) end)
end
local toggle=text(gui,UDim2.new(0,10,0,110),UDim2.fromOffset(96,30),true)
toggle.Text="LAB   M"
toggle.Visible=game.UserInputService.TouchEnabled
toggle.Activated:Connect(function() act("Toggle") end)
game.ContextActionService:BindActionAtPriority("SMDevLab",function(_,state,input)
	local key=input.KeyCode
	if game.UserInputService:GetFocusedTextBox() or (key~=Enum.KeyCode.M and not panel.Visible) then return Enum.ContextActionResult.Pass end
	if state==Enum.UserInputState.Begin then act(key==Enum.KeyCode.M and "Toggle" or actions[table.find(keys,key)]) end
	return Enum.ContextActionResult.Sink
end,false,5000,Enum.KeyCode.M,table.unpack(keys))
remote.OnClientEvent:Connect(function(on,distance,speed,stance,cover)
	panel.Visible=on
	clear()
	if not on then return end
	title.Text=string.format("%d studs   /   %d u/s   /   %s   /   %s",distance,speed,({"Stand","Crouch","Prone"})[stance],cover and "Cover" or "Open")
end)
local geometry=require(rs.CombatGeometry)
task.spawn(function()
	while gui.Parent do
		task.wait(.3)
		if not boxes or not panel.Visible then continue end
		local deck=workspace:FindFirstChild("MercerTestDeck")
		local models={deck and deck:FindFirstChild("LabTarget")}
		for _,p in game.Players:GetPlayers() do if p.Character and p~=player then table.insert(models,p.Character) end end
		for part,outline in visuals do if not part.Parent then outline:Destroy() visuals[part]=nil end end
		for _,model in models do
			for _,part in model:GetChildren() do
				if part:IsA("BasePart") and geometry.body[part.Name] and not visuals[part] then
					local box=Instance.new("SelectionBox")
					box.Adornee=part box.LineThickness=.022 box.Color3=Color3.fromRGB(93,220,218)
					box.Parent=part visuals[part]=box
				end
			end
		end
	end
end)
rs:WaitForChild("SMCombatResult").OnClientEvent:Connect(function(o)
	if not panel.Visible then return end
	status.Text=string.format("#%d   %s   %s\n%.1f damage   /   %.1f plate   /   %.0f ms rewind",o.seq,o.finish or o.status,o.region or "",o.damage,o.armor,o.rewind*1000)
	if lines and o.origin and o.point and (o.point-o.origin).Magnitude>.05 then
		local part=Instance.new("Part")
		part.Name="QAPath" part.Anchored=true part.CanCollide=false part.CanTouch=false part.CanQuery=false
		part.Material=Enum.Material.Neon part.Color=Color3.fromRGB(240,192,102)
		part.Size=Vector3.new(.024,.024,(o.point-o.origin).Magnitude)
		part.CFrame=CFrame.lookAt((o.origin+o.point)*.5,o.point)
		part.Parent=workspace game.Debris:AddItem(part,.8)
	end
end)
