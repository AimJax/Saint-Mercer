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
local grid=new("Frame",panel,{Position=UDim2.fromOffset(18,78),Size=UDim2.fromOffset(504,324),BackgroundColor3=Color3.fromRGB(13,17,20),BorderSizePixel=0,Active=true,ClipsDescendants=true})
local info=new("TextLabel",panel,{Position=UDim2.fromOffset(18,405),Size=UDim2.fromOffset(504,20),BackgroundTransparency=1,Text="",TextSize=12,TextColor3=Color3.fromRGB(192,202,212),TextXAlignment=Enum.TextXAlignment.Left})
local rotate=button(panel,"Rotate [R]",UDim2.fromOffset(18,429),UDim2.fromOffset(120,26))
local actions=button(panel,"Actions",UDim2.fromOffset(146,429),UDim2.fromOffset(110,26))
actions.Visible=Input.IsTouch()
local shortcut=new("ScreenGui",pg,{Name="SMInventoryShortcut",ResetOnSpawn=false,DisplayOrder=4})
local toggle=button(shortcut,"INV",UDim2.new(1,-98,0,60),UDim2.fromOffset(82,36))
local data,selected,drag,busy=nil,nil,nil,false
local context,dialog
local function clearMenus()
	if context then context:Destroy();context=nil end
	if dialog then dialog:Destroy();dialog=nil end
end
local cellW,cellH=63,54
local function canOpen()
	local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return h and h.Health>0 and not h:GetAttribute("SMRagdolled") and not Input.IsWardrobeOpen() and not h.SeatPart
end
local function layout()
	local camera=workspace.CurrentCamera
	if camera then scale.Scale=math.min(1,(camera.ViewportSize.X-24)/540,(camera.ViewportSize.Y-24)/465) end
	actions.Visible=Input.IsTouch()
	toggle.Visible=not gui.Enabled and not Input.IsWardrobeOpen()
	toggle.Text=Input.IsTouch() and "INV" or "INV [TAB]"
end
local function find(id)
	for _,item in ipairs(data and data.Items or {}) do if item.Id==id then return item end end
end
local function render() end
local function request(action,fields)
	if busy or (fields and not data) then return end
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
local tiles={}
local ghost,highlight
local function point(input)
	if input.UserInputType==Enum.UserInputType.Touch then return Vector2.new(input.Position.X,input.Position.Y) end
	return UIS:GetMouseLocation()
end
local function dimensions(item,rotated)
	local d=definitions[item.DefinitionId]
	return rotated and d.Height or d.Width,rotated and d.Width or d.Height
end
local function candidate()
	local item=find(drag.Id)
	local w,h=dimensions(item,drag.Rotated)
	local size=Vector2.new(cellW,cellH)*scale.Scale
	local origin=grid.AbsolutePosition
	local top=drag.Position-Vector2.new((w*cellW-3)*scale.Scale,(h*cellH-3)*scale.Scale)*0.5
	local relative=top-origin
	local x,y=math.floor(relative.X/size.X+.5)+1,math.floor(relative.Y/size.Y+.5)+1
	local pointer=drag.Position-origin
	local px,py=math.floor(pointer.X/size.X)+1,math.floor(pointer.Y/size.Y)+1
	for _,other in ipairs(data.Items) do
		if other.Id~=item.Id then
			local ow,oh=dimensions(other,other.Rotated)
			if px>=other.X and px<other.X+ow and py>=other.Y and py<other.Y+oh and other.DefinitionId==item.DefinitionId and other.Condition==item.Condition and other.Quantity<definitions[item.DefinitionId].MaxStack then
				return "Merge",other.X,other.Y,ow,oh,other.Id,top
			end
		end
	end
	local valid=x>=1 and y>=1 and x+w-1<=data.Width and y+h-1<=data.Height
	for _,other in ipairs(data.Items) do
		if other.Id~=item.Id then
			local ow,oh=dimensions(other,other.Rotated)
			if x<other.X+ow and x+w>other.X and y<other.Y+oh and y+h>other.Y then valid=false end
		end
	end
	return valid and "Move" or "Invalid",x,y,w,h,nil,top
end
local function beginDrag(item,input)
	if busy or drag then return end
	if dialog then return end
	clearMenus()
	choose(item)
	local p=point(input)
	local tile=tiles[item.Id]
	drag={Id=item.Id,Input=input,Start=p,Position=p,Rotated=item.Rotated,Tile=tile,Active=false}
end
local function clearDrag()
	if drag and drag.Tile and drag.Tile.Parent then drag.Tile.TextTransparency=0;drag.Tile.BackgroundTransparency=0 end
	drag=nil
	if ghost then ghost:Destroy();ghost=nil end
	if highlight then highlight:Destroy();highlight=nil end
end
local function ghostUpdate()
	if not drag then return end
	local item=find(drag.Id)
	if not item then return end
	drag.Active=true
	local action,x,y,w,h,_,top=candidate()
	local dw,dh=dimensions(item,drag.Rotated)
	local color=action=="Invalid" and Color3.fromRGB(9,11,13) or Color3.fromRGB(18,22,26)
	if not ghost then
		ghost=new("TextLabel",gui,{BackgroundColor3=Color3.fromRGB(59,73,81),BackgroundTransparency=.12,BorderSizePixel=0,ZIndex=30,TextColor3=Color3.fromRGB(235,239,243),Font=Enum.Font.GothamMedium,TextWrapped=true})
		new("UIStroke",ghost,{Color=Color3.fromRGB(184,204,216),Thickness=1})
		highlight=new("Frame",grid,{BackgroundTransparency=.35,BorderSizePixel=0,ZIndex=10})
		new("UIStroke",highlight,{Thickness=1,Transparency=.45})
	end
	drag.Tile.TextTransparency=.75
	drag.Tile.BackgroundTransparency=.7
	ghost.Text=definitions[item.DefinitionId].Name..(item.Quantity>1 and "\n×"..item.Quantity or "")
	ghost.TextSize=math.max(10,12*scale.Scale)
	ghost.Position=UDim2.fromOffset(top.X,top.Y)
	ghost.Size=UDim2.fromOffset((dw*cellW-3)*scale.Scale,(dh*cellH-3)*scale.Scale)
	highlight.Position=UDim2.fromOffset((x-1)*cellW,(y-1)*cellH)
	highlight.Size=UDim2.fromOffset(w*cellW-1,h*cellH-1)
	highlight.Visible=x>=1 and y>=1 and x+w-1<=data.Width and y+h-1<=data.Height
	highlight.BackgroundColor3=color
	highlight:FindFirstChildOfClass("UIStroke").Color=action=="Invalid" and Color3.fromRGB(65,65,65) or Color3.fromRGB(150,150,150)
end
local function menuButton(parent,label,y,enabled)
	local b=button(parent,label,UDim2.fromOffset(4,y),UDim2.new(1,-8,0,32))
	b.ZIndex=42
	b.AutoButtonColor=enabled
	b.Active=enabled
	b.TextColor3=enabled and Color3.fromRGB(235,235,235) or Color3.fromRGB(105,105,105)
	return b
end
local function splitPrompt(item)
	clearMenus()
	dialog=new("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.45,Active=true,ZIndex=50})
	local card=new("Frame",dialog,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(280,174),BackgroundColor3=Color3.fromRGB(28,32,36),BorderSizePixel=0,ZIndex=51})
	local heading=new("TextLabel",card,{Position=UDim2.fromOffset(12,8),Size=UDim2.fromOffset(256,32),BackgroundTransparency=1,Text="Split "..definitions[item.DefinitionId].Name,TextColor3=Color3.new(1,1,1),TextSize=16,ZIndex=52})
	local amount=new("TextBox",card,{Position=UDim2.fromOffset(16,48),Size=UDim2.fromOffset(248,38),BackgroundColor3=Color3.fromRGB(16,19,22),TextColor3=Color3.new(1,1,1),Text=tostring(math.floor(item.Quantity/2)),TextSize=20,ClearTextOnFocus=false,ZIndex=52})
	local hint=new("TextLabel",card,{Position=UDim2.fromOffset(12,89),Size=UDim2.fromOffset(256,22),BackgroundTransparency=1,Text="Enter 1–"..(item.Quantity-1),TextColor3=Color3.fromRGB(170,170,170),TextSize=13,ZIndex=52})
	local yes=button(card,"Yes",UDim2.fromOffset(16,126),UDim2.fromOffset(120,32))
	local cancel=button(card,"Cancel",UDim2.fromOffset(144,126),UDim2.fromOffset(120,32))
	yes.ZIndex=52;cancel.ZIndex=52
	cancel.Activated:Connect(clearMenus)
	yes.Activated:Connect(function()
		local n=tonumber(amount.Text)
		if not n or n%1~=0 or n<1 or n>=item.Quantity then hint.Text="Invalid amount (1–"..(item.Quantity-1)..")";return end
		clearMenus()
		request("Split",{Id=item.Id,Quantity=n})
	end)
end
local function openMenu(item,pos)
	if busy or dialog then return end
	clearDrag()
	clearMenus()
	choose(item)
	local viewport=workspace.CurrentCamera.ViewportSize
	context=new("Frame",gui,{Position=UDim2.fromOffset(math.clamp(pos.X,0,math.max(0,viewport.X-148)),math.clamp(pos.Y,0,math.max(0,viewport.Y-76))),Size=UDim2.fromOffset(148,76),BackgroundColor3=Color3.fromRGB(22,25,28),BorderSizePixel=0,ZIndex=41,Active=true})
	local split=menuButton(context,"Split",4,item.Quantity>1)
	local drop=menuButton(context,"Drop",40,true)
	if item.Quantity>1 then split.Activated:Connect(function() splitPrompt(item) end) end
	drop.Activated:Connect(function() clearMenus();request("Drop",{Id=item.Id}) end)
end
render=function()
	clearDrag()
	clearMenus()
	table.clear(tiles)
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
		tiles[item.Id]=tile
		tile.TextWrapped=true
		tile.TextSize=12
		tile.BackgroundColor3=Color3.fromRGB(59,73,81)
		new("UIStroke",tile,{Color=Color3.fromRGB(95,111,121),Thickness=1})
		tile.InputBegan:Connect(function(input)
			if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then beginDrag(item,input)
			elseif input.UserInputType==Enum.UserInputType.MouseButton2 then openMenu(item,point(input)) end
		end)
	end
	if not find(selected) then selected=nil end
	if data.Error then info.Text=data.Error elseif selected then choose(find(selected)) else info.Text="Select or drag an item" end
end
UIS.InputChanged:Connect(function(input)
	if not drag then return end
	if input==drag.Input or input.UserInputType==Enum.UserInputType.MouseMovement and drag.Input.UserInputType==Enum.UserInputType.MouseButton1 then
		drag.Position=point(input)
		if drag.Active or (drag.Position-drag.Start).Magnitude>3 then ghostUpdate() end
	end
end)
UIS.InputEnded:Connect(function(input)
	if not drag or input~=drag.Input and not (input.UserInputType==Enum.UserInputType.MouseButton1 and drag.Input.UserInputType==Enum.UserInputType.MouseButton1) then return end
	drag.Position=point(input)
	local d=drag
	local action,x,y,_,_,target=candidate()
	clearDrag()
	if not gui.Enabled or not d.Active then return end
	if action=="Merge" then request("Merge",{Id=d.Id,Target=target})
	elseif action=="Move" then
		local item=find(d.Id)
		if item.X~=x or item.Y~=y or item.Rotated~=d.Rotated then request("Move",{Id=d.Id,X=x,Y=y,Rotated=d.Rotated}) end
	else info.Text="Cannot place item here" end
end)
UIS.WindowFocusReleased:Connect(clearDrag)
local function rotateItem()
	if dialog then return end
	if drag then drag.Rotated=not drag.Rotated;ghostUpdate();return end
	local item=find(selected)
	if item then request("Move",{Id=item.Id,X=item.X,Y=item.Y,Rotated=not item.Rotated}) end
end
rotate.Activated:Connect(rotateItem)
actions.Activated:Connect(function() local item=find(selected);if item then openMenu(item,actions.AbsolutePosition) end end)
local function setOpen(open)
	if open and not canOpen() then warn("[Inventory] Open blocked: character unavailable, seated, ragdolled or wardrobe open"); return end
	clearDrag()
	clearMenus()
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
	if context and (input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch) then
		local p=point(input);local a=context.AbsolutePosition;local b=a+context.AbsoluteSize
		if p.X<a.X or p.Y<a.Y or p.X>b.X or p.Y>b.Y then clearMenus() end
	end
	if gui.Enabled and not UIS:GetFocusedTextBox() and input.KeyCode==Enum.KeyCode.R then rotateItem() end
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
