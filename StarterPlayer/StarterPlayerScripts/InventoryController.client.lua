local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local StarterGui=game:GetService("StarterGui")
local Input=require(script.Parent:WaitForChild("InputController"))
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local remote=RS:WaitForChild("SMInventory",10)
if not remote then warn("[Inventory] SMInventory remote missing; check InventoryService"); return end
local definitions=require(RS:WaitForChild("ItemDefinitions"))
local function new(class,parent,props)
	local o=Instance.new(class)
	for k,v in pairs(props) do o[k]=v end
	o.Parent=parent
	return o
end
local function button(parent,text,pos,size)
	return new("TextButton",parent,{Text=text,Position=pos,Size=size,BackgroundColor3=Color3.fromRGB(48,55,62),BorderSizePixel=0,TextColor3=Color3.fromRGB(230,234,238),TextSize=14,Font=Enum.Font.GothamMedium})
end
local gui=new("ScreenGui",pg,{Name="SMInventoryUI",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=15,Enabled=false})
local shade=new("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(8,11,14),BackgroundTransparency=0.25,BorderSizePixel=0,Active=true})
local panel=new("Frame",shade,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(540,465),BackgroundColor3=Color3.fromRGB(24,29,34),BorderSizePixel=0})
local scale=new("UIScale",panel,{Scale=1})
local title=new("TextLabel",panel,{Position=UDim2.fromOffset(18,12),Size=UDim2.fromOffset(420,32),BackgroundTransparency=1,Text="INVENTORY",Font=Enum.Font.GothamBold,TextSize=20,TextColor3=Color3.fromRGB(232,235,238),TextXAlignment=Enum.TextXAlignment.Left})
local close=button(panel,"X",UDim2.fromOffset(484,12),UDim2.fromOffset(38,32))
local status=new("TextLabel",panel,{Position=UDim2.fromOffset(18,46),Size=UDim2.fromOffset(504,24),BackgroundTransparency=1,Text="",TextColor3=Color3.fromRGB(168,181,192),TextSize=13,TextXAlignment=Enum.TextXAlignment.Left})
local grid=new("Frame",panel,{Position=UDim2.fromOffset(18,78),Size=UDim2.fromOffset(504,324),BackgroundColor3=Color3.fromRGB(13,17,20),BorderSizePixel=0,Active=true})
local info=new("TextLabel",panel,{Position=UDim2.fromOffset(18,405),Size=UDim2.fromOffset(504,20),BackgroundTransparency=1,Text="",TextSize=12,TextColor3=Color3.fromRGB(192,202,212),TextXAlignment=Enum.TextXAlignment.Left})
local rotate=button(panel,"Rotate [R]",UDim2.fromOffset(18,429),UDim2.fromOffset(120,26))
local split=button(panel,"Split 1",UDim2.fromOffset(146,429),UDim2.fromOffset(110,26))
local merge=button(panel,"Merge",UDim2.fromOffset(264,429),UDim2.fromOffset(110,26))
local shortcut=new("ScreenGui",pg,{Name="SMInventoryShortcut",ResetOnSpawn=false,DisplayOrder=4})
local toggle=button(shortcut,"INV",UDim2.new(1,-98,0,60),UDim2.fromOffset(82,36))
local data,selected,drag,busy,mergeMode=nil,nil,nil,false,false
local cellW,cellH=63,54
local function canOpen()
	local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return h and h.Health>0 and not h:GetAttribute("SMRagdolled") and not Input.IsWardrobeOpen() and not h.SeatPart
end
local function layout()
	local camera=workspace.CurrentCamera
	if camera then scale.Scale=math.min(1,(camera.ViewportSize.X-24)/540,(camera.ViewportSize.Y-24)/465) end
	toggle.Visible=not gui.Enabled and not Input.IsWardrobeOpen()
	toggle.Text=Input.IsTouch() and "INV" or "INV [TAB]"
end
local function find(id)
	for _,item in ipairs(data and data.Items or {}) do if item.Id==id then return item end end
end
local function render() end
local function request(action,fields)
	if busy then return end
	busy=true
	if fields then fields.Revision=data.Revision end
	local ok,result=pcall(function() return remote:InvokeServer(action,fields) end)
	busy=false
	if ok and result then data=result; render() else info.Text="Connection failed" end
end
local function choose(item)
	selected=item.Id
	info.Text=definitions[item.DefinitionId].Name.."  |  Condition "..math.round(item.Condition).."%  |  "..item.Quantity.." unit(s)"
end
local function point(input) return Vector2.new(input.Position.X,input.Position.Y) end
local function beginDrag(item,input)
	if busy then return end
	if mergeMode and selected and selected~=item.Id then
		mergeMode=false
		request("Merge",{Id=selected,Target=item.Id})
		return
	end
	choose(item)
	local p=point(input)
	drag={Id=item.Id,Input=input,Start=p,Position=p,Rotated=item.Rotated,Offset=p-(grid.AbsolutePosition+Vector2.new((item.X-1)*cellW,(item.Y-1)*cellH)*scale.Scale)}
end
local ghost
local function clearDrag()
	drag=nil
	if ghost then ghost:Destroy();ghost=nil end
end
local function ghostUpdate()
	if not drag then return end
	local item=find(drag.Id)
	if not item then return end
	local d=definitions[item.DefinitionId]
	local w,h=drag.Rotated and d.Height or d.Width,drag.Rotated and d.Width or d.Height
	if not ghost then ghost=new("Frame",gui,{BackgroundColor3=Color3.fromRGB(103,145,169),BackgroundTransparency=.45,BorderSizePixel=0,ZIndex=20}) end
	local p=drag.Position-drag.Offset
	ghost.Position=UDim2.fromOffset(p.X,p.Y)
	ghost.Size=UDim2.fromOffset(w*cellW*scale.Scale,h*cellH*scale.Scale)
end
render=function()
	for _,child in ipairs(grid:GetChildren()) do child:Destroy() end
	if not data then return end
	status.Text=string.format("TEST STORAGE   |   %.2f kg   |   %d x %d",data.Weight,data.Width,data.Height)
	for y=1,data.Height do for x=1,data.Width do
		new("Frame",grid,{Position=UDim2.fromOffset((x-1)*cellW,(y-1)*cellH),Size=UDim2.fromOffset(cellW-1,cellH-1),BackgroundColor3=Color3.fromRGB(34,40,46),BorderSizePixel=0})
	end end
	for _,item in ipairs(data.Items) do
		local d=definitions[item.DefinitionId]
		local w,h=item.Rotated and d.Height or d.Width,item.Rotated and d.Width or d.Height
		local tile=button(grid,d.Name..(item.Quantity>1 and "\n×"..item.Quantity or ""),UDim2.fromOffset((item.X-1)*cellW+1,(item.Y-1)*cellH+1),UDim2.fromOffset(w*cellW-3,h*cellH-3))
		tile.TextWrapped=true
		tile.TextSize=12
		tile.BackgroundColor3=Color3.fromRGB(59,73,81)
		tile.InputBegan:Connect(function(input)
			if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then beginDrag(item,input)
			elseif input.UserInputType==Enum.UserInputType.MouseButton2 then choose(item);info.Text ..= "  |  Use actions below" end
		end)
	end
	if not find(selected) then selected=nil end
	if data.Error then info.Text=data.Error elseif selected then choose(find(selected)) else info.Text="Select or drag an item" end
end
UIS.InputChanged:Connect(function(input)
	if not drag then return end
	if input==drag.Input or input.UserInputType==Enum.UserInputType.MouseMovement and drag.Input.UserInputType==Enum.UserInputType.MouseButton1 then
		drag.Position=point(input)
		if (drag.Position-drag.Start).Magnitude>5 then ghostUpdate() end
	end
end)
UIS.InputEnded:Connect(function(input)
	if not drag or input~=drag.Input and not (input.UserInputType==Enum.UserInputType.MouseButton1 and drag.Input.UserInputType==Enum.UserInputType.MouseButton1) then return end
	local d=drag
	clearDrag()
	if not gui.Enabled or (d.Position-d.Start).Magnitude<=5 then return end
	local p=(d.Position-d.Offset-grid.AbsolutePosition)/scale.Scale
	local x,y=math.floor(p.X/cellW+.5)+1,math.floor(p.Y/cellH+.5)+1
	request("Move",{Id=d.Id,X=x,Y=y,Rotated=d.Rotated})
end)
local function rotateItem()
	if drag then drag.Rotated=not drag.Rotated;ghostUpdate();return end
	local item=find(selected)
	if item then request("Move",{Id=item.Id,X=item.X,Y=item.Y,Rotated=not item.Rotated}) end
end
rotate.Activated:Connect(rotateItem)
split.Activated:Connect(function() if selected then request("Split",{Id=selected,Quantity=1}) end end)
merge.Activated:Connect(function() if selected then mergeMode=true;info.Text="Select destination stack" end end)
local function setOpen(open)
	if open and not canOpen() then warn("[Inventory] Open blocked: character unavailable, seated, ragdolled or wardrobe open"); return end
	clearDrag()
	mergeMode=false
	gui.Enabled=open
	Input.ResetSprint()
	layout()
	if open then request("Get") end
end
close.Activated:Connect(function() setOpen(false) end)
toggle.Activated:Connect(function() setOpen(not gui.Enabled) end)
CAS:BindActionAtPriority("SMInventoryToggle",function(_,state)
	if UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
	if state==Enum.UserInputState.Begin then setOpen(not gui.Enabled) end
	return Enum.ContextActionResult.Sink
end,false,Enum.ContextActionPriority.High.Value+2,Enum.KeyCode.Tab)
UIS.InputBegan:Connect(function(input,processed)
	if not processed and gui.Enabled and input.KeyCode==Enum.KeyCode.R then rotateItem() end
end)
game:GetService("RunService").RenderStepped:Connect(function()
	if gui.Enabled and not canOpen() then setOpen(false) end
end)
Input.Changed:Connect(layout)
local cameraConnection
local function bindCamera()
	if cameraConnection then cameraConnection:Disconnect() end
	if workspace.CurrentCamera then cameraConnection=workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout) end
	layout()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
bindCamera()
task.spawn(function()
	for attempt=1,20 do
		local ok=pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
		end)
		if ok then return end
		task.wait(0.25)
	end
	warn("[Inventory] Could not disable default Roblox player list")
end)
player.CharacterAdded:Connect(function() setOpen(false) end)
print("[Inventory] Controller ready; Tab or INV button")
