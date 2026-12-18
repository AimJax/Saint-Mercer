local Bind=require(game:GetService("ReplicatedStorage"):WaitForChild("MercerBindings"))
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local StarterGui=game:GetService("StarterGui")
local Input=require(script.Parent:WaitForChild("InputController"))
local Theme=require(script.Parent:WaitForChild("UITheme"))
local CharacterState=require(script.Parent:WaitForChild("CharacterState"))
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local remote=RS:WaitForChild("SMInventory",10)
if not remote then warn("[Inventory] SMInventory remote missing; check InventoryService"); return end
local definitions=require(RS:WaitForChild("ItemDefinitions"))
-- The touch layout shares the same inventory service and revision protocol.
Theme.prepareEquipment()
if not UIS.TouchEnabled then
	require(script.Parent:WaitForChild("AfterHoursInventory")).mount()
	return
end
local function new(class,parent,props)
	local o=Instance.new(class)
	for k,v in pairs(props) do o[k]=v end
	o.Parent=parent
	return o
end
local function button(parent,text,pos,size)
	return new("TextButton",parent,{Text=text,Position=pos,Size=size,BackgroundColor3=Theme.Button,BorderSizePixel=0,TextColor3=Theme.Text,TextSize=14,Font=Enum.Font.GothamMedium})
end
local gui=new("ScreenGui",pg,{Name="SMInventoryUI",ResetOnSpawn=false,IgnoreGuiInset=true,ScreenInsets=Enum.ScreenInsets.None,ClipToDeviceSafeArea=false,DisplayOrder=15,Enabled=false})
local shade=new("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(8,11,14),BackgroundTransparency=0.82,BorderSizePixel=0,Active=true})
local safeGui=new("ScreenGui",pg,{Name="SMInventorySafeArea",ResetOnSpawn=false,ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets,ClipToDeviceSafeArea=true})
local safeFrame=new("Frame",safeGui,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Active=false})
local panel=new("Frame",shade,{AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-24,.5,0),Size=UDim2.fromOffset(492,430),BackgroundColor3=Theme.Panel,BackgroundTransparency=.12,BorderSizePixel=0})
new("UICorner",panel,{CornerRadius=UDim.new(0,3)})
new("UIStroke",panel,{Color=Theme.Line,Transparency=.55,Thickness=1})
local scale=new("UIScale",panel,{Scale=1})
local close=button(panel,"X",UDim2.fromOffset(454,6),UDim2.fromOffset(32,26))
local status=new("TextLabel",panel,{Position=UDim2.fromOffset(6,6),Size=UDim2.fromOffset(440,26),BackgroundTransparency=1,Text="",TextColor3=Theme.Muted,TextSize=13,TextXAlignment=Enum.TextXAlignment.Left})
local scroll=new("ScrollingFrame",panel,{Position=UDim2.fromOffset(6,36),Size=UDim2.fromOffset(480,360),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.fromOffset(0,360),ScrollBarThickness=4,ScrollingDirection=Enum.ScrollingDirection.Y,ScrollingEnabled=false,ClipsDescendants=true})
local hotbar=new("Frame",panel,{Name="QuickAccess",BackgroundTransparency=1,Size=UDim2.fromOffset(480,84)})
local hotTitle=new("TextLabel",hotbar,{Text="QUICK ACCESS",Size=UDim2.fromOffset(480,20),BackgroundTransparency=1,TextColor3=Theme.Muted,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left})
local hotSlots={}
for i=1,5 do
	local b=button(hotbar,Bind.label(Bind.Quick[i]).."\n+",UDim2.fromOffset((i-1)*97,22),UDim2.fromOffset(92,58))
	b.Name="QuickSlot"..i;b.TextWrapped=true;b.TextSize=12;b.AutoButtonColor=false
	new("UICorner",b,{CornerRadius=UDim.new(0,3)})
	new("UIStroke",b,{Color=Theme.Line,Transparency=.4,Thickness=1})
	hotSlots[i]=b
end
local grid=new("Frame",scroll,{Position=UDim2.fromOffset(0,0),Size=UDim2.fromOffset(480,360),BackgroundColor3=Theme.Cell,BorderSizePixel=0,Active=true,ClipsDescendants=true})
local info=new("TextLabel",panel,{Position=UDim2.fromOffset(6,398),Size=UDim2.fromOffset(390,26),BackgroundTransparency=1,Text="",TextSize=12,TextTruncate=Enum.TextTruncate.AtEnd,TextColor3=Theme.Muted,TextXAlignment=Enum.TextXAlignment.Left})
local rotate=button(panel,"Rotate [R]",UDim2.fromOffset(454,398),UDim2.fromOffset(32,26))
local actions=button(panel,"Actions",UDim2.fromOffset(416,398),UDim2.fromOffset(32,26))
local quick=button(panel,"Transfer",UDim2.fromOffset(370,398),UDim2.fromOffset(42,26))
local quickMode=false
local function mobile() return UIS.TouchEnabled or Input.IsTouch() end
for _,object in ipairs({close,rotate,actions,quick}) do new("UICorner",object,{CornerRadius=UDim.new(0,3)}) end
actions.Visible=mobile()
quick.Visible=mobile()
local shortcut=new("ScreenGui",pg,{Name="SMInventoryShortcut",ResetOnSpawn=false,DisplayOrder=4})
local toggle=button(shortcut,"INV",UDim2.new(1,-62,0,60),UDim2.fromOffset(44,44))
local MobileLayout=require(script.Parent:WaitForChild("MobileHUDLayout"))
shortcut.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
shortcut.ClipToDeviceSafeArea=true
local function layoutShortcut()
	MobileLayout.Place(shortcut,toggle,"Inventory")
	MobileLayout.Style(toggle,false)
end
shortcut:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutShortcut)
layoutShortcut()
Theme.Icon(close,"Close")
Theme.Icon(rotate,"Rotate")
Theme.Icon(actions,"Utility")
Theme.Icon(toggle,"Inventory")
quick.Text="⇄";quick.TextScaled=true
new("UIStroke",toggle,{Color=Theme.Line,Transparency=.35,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
new("UICorner",toggle,{CornerRadius=UDim.new(0,4)})
local slotAction=new("BindableEvent",gui,{Name="ClothingSlotAction"})
local data,selected,drag,busy=nil,nil,nil,false
local supplyY
local bagGrid
local function multiple() return data and (data.Backpack or data.Inspected or data.Holster or data.Sling or data.Armor) end
local function canScroll() return data~=nil and scroll.AbsoluteCanvasSize.Y>scroll.AbsoluteWindowSize.Y+1 end
local function refreshTouchControls()
	quick.BackgroundColor3=quickMode and Theme.Active or Theme.Button
	quick.Visible=mobile()

end

local sections={}
local equipmentButtons={}
local equipmentOrder={"Armor","Holster","Sling"}
local legacyGearSlots={armor_carrier="Armor",pistol_holster="Holster",weapon_sling="Sling",backpack="Backpack"}
local function wearableSlot(item)
	local d=definitions[item.DefinitionId]
	return d.EquipmentSlot or legacyGearSlots[item.DefinitionId] or d.ClothingSlot or (d.ContainerType=="StandardBackpack" and "Backpack")
end
local context,dialog
local clothingOverlay
local function showClothing(visible)
	clothingOverlay=pg:FindFirstChild("SMClothingOverlay")
	if clothingOverlay then clothingOverlay.DisplayOrder=visible and 16 or 14 end
end
local function clearMenus()
	if context then context:Destroy();context=nil end
	if dialog then dialog:Destroy();dialog=nil;showClothing(true) end
end
local cellW,cellH=60,60
-- Use scale fractions rather than fractional UDim offsets (which are integer
-- pixel offsets). Two rendered pixels keep lines visible on downscaled phones.
local function resizeGridLines(targetGrid)
	local grid=targetGrid or grid
	local lines=grid:FindFirstChild("GridLines")
	if not lines then return end
	local size=grid.AbsoluteSize
	if size.X<=0 or size.Y<=0 then return end
	-- Keep raster coverage, but soften mobile separators to match desktop weight.
	local mobile=UIS.TouchEnabled
	local thickness=mobile and 2 or 1.5
	local opacity=mobile and math.clamp(size.X/480*.65,.25,.55) or 1
	for _,line in ipairs(lines:GetChildren()) do
		line.BackgroundTransparency=1-opacity
		if line.Name=="Vertical" then
			line.Size=UDim2.fromScale(thickness/size.X,1)
		elseif line.Name=="Horizontal" then
			line.Size=UDim2.fromScale(1,thickness/size.Y)
		end
	end
end
grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() resizeGridLines(grid) end)
local function canOpen()
	local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return h and CharacterState.Resolve(h,false,os.clock())=="Grounded"
end
local function layout()
	local camera=workspace.CurrentCamera
	if camera then
		local viewport=camera.ViewportSize
		local safeSize=safeFrame.AbsoluteSize
		local safeOrigin=safeFrame.AbsolutePosition-shade.AbsolutePosition
		-- Device geometry is independent of the last input device (including Studio emulation).
		local touch=UIS.TouchEnabled or Input.IsTouch() or safeSize.X<900 or safeOrigin.X>8
		if safeSize.X<1 or safeSize.Y<1 then safeSize=viewport;safeOrigin=Vector2.zero end
		local margin=touch and 6 or math.clamp(viewport.X*.018,10,24)
		local portrait=touch and safeSize.Y>safeSize.X
		local maxW=portrait and safeSize.X-2*margin or safeSize.X*.55-2*margin
		local maxH=portrait and safeSize.Y*.64 or safeSize.Y-2*margin
		local reserved=touch and 100 or 70
		local factor=math.max(.1,math.min(touch and 1.35 or 1,maxW/492,(maxH-reserved)/360))
		if not touch then factor=math.max(.1,math.min(1,maxW/492,maxH/430)) end
		scale.Scale=factor
		local header=touch and (44/factor+6) or 36
		local footer=touch and (44/factor+6) or 34
		local control=touch and 44/factor or 32
		local gap=touch and math.max(8,6/factor) or 8
		local slotHeight=touch and math.max(58,44/factor) or 58
		local quickHeight=gap+slotHeight+gap+22+gap
		-- Extend the storage viewport without shrinking grid cells or exceeding safe bounds.
		local availableHeight=maxH/factor-header-footer-quickHeight
		local storageHeight=math.max(100,math.min(360,availableHeight))
		local panelHeight=header+quickHeight+storageHeight+footer
		panel.Size=UDim2.fromOffset(492,panelHeight)
		hotbar.Position=UDim2.fromOffset(6,0)
		hotbar.Size=UDim2.fromOffset(480,header+gap+slotHeight)
		hotTitle.Position=UDim2.fromOffset(0,0)
		hotTitle.Size=UDim2.fromOffset(474-control,header+gap)
		hotTitle.TextYAlignment=Enum.TextYAlignment.Center
		for i,b in ipairs(hotSlots) do
			b.Position=UDim2.fromOffset((i-1)*97,header+gap)
			b.Size=UDim2.fromOffset(92,slotHeight)
		end
		scroll.Position=UDim2.fromOffset(6,header+quickHeight)
		close.Size=UDim2.fromOffset(control,touch and control or 26)
		close.Position=UDim2.fromOffset(486-control,3)
		status.Position=UDim2.fromOffset(6,header+gap+slotHeight+gap)
		status.Size=UDim2.fromOffset(480,22)
		status.TextTruncate=Enum.TextTruncate.AtEnd
		rotate.Size=close.Size
		actions.Size=close.Size
		local footerY=header+quickHeight+storageHeight+2
		rotate.Position=UDim2.fromOffset(486-control,footerY)
		actions.Position=UDim2.fromOffset(480-2*control,footerY)
		info.Position=UDim2.fromOffset(6,footerY)
		quick.Size=close.Size
		quick.Position=UDim2.fromOffset(474-3*control,footerY)
		info.Size=UDim2.fromOffset(math.max(40,468-(touch and 3 or 2)*control),footer-4)
		scroll.Size=UDim2.fromOffset(480,storageHeight)
		cellW=60
		grid.Size=UDim2.fromOffset(8*cellW,360)
		local left,top,width,height
		if portrait then
			panel.AnchorPoint=Vector2.new(.5,1)
			panel.Position=UDim2.fromOffset(safeOrigin.X+safeSize.X/2,safeOrigin.Y+safeSize.Y-margin)
			left=safeOrigin.X+margin;top=safeOrigin.Y+48
			width=safeSize.X-2*margin;height=math.max(1,safeSize.Y-panelHeight*factor-48-2*margin)
		else
			panel.AnchorPoint=Vector2.new(1,.5)
			panel.Position=UDim2.fromOffset(safeOrigin.X+safeSize.X-margin,safeOrigin.Y+safeSize.Y/2)
			left=safeOrigin.X+margin;top=safeOrigin.Y+(touch and 48 or 0)
			width=math.max(1,safeSize.X-492*factor-3*margin)
			height=math.max(1,safeSize.Y-(touch and 48 or 0)-margin)
		end
		gui:SetAttribute("PreviewX",left)
		gui:SetAttribute("PreviewY",top)
		gui:SetAttribute("PreviewWidth",width)
		gui:SetAttribute("PreviewHeight",height)
		gui:SetAttribute("PreviewPortrait",portrait)
	end
	actions.Visible=mobile()
	refreshTouchControls()
	toggle.Visible=(UIS.TouchEnabled or Input.IsTouch()) and not gui.Enabled
end
local function find(id)
	for _,item in ipairs(data and data.Items or {}) do if item.Id==id then return item,data end end
	for _,item in ipairs(data and data.Backpack and data.Backpack.Items or {}) do if item.Id==id then return item,data.Backpack end end
	for _,item in ipairs(data and data.Armor and data.Armor.Items or {}) do if item.Id==id then return item,data.Armor end end
	for _,item in ipairs(data and data.Sling and data.Sling.Items or {}) do if item.Id==id then return item,data.Sling end end
	for _,item in ipairs(data and data.Holster and data.Holster.Items or {}) do if item.Id==id then return item,data.Holster end end
	for _,item in ipairs(data and data.Inspected and data.Inspected.Items or {}) do if item.Id==id then return item,data.Inspected end end
end
local function render() end
local function request(action,fields)
	if busy or (fields and not data) then return end
	busy=true
	if fields then fields.Revision=data.Revision end
	local ok,result=pcall(function() return remote:InvokeServer(action,fields) end)
	busy=false
	if ok and result then
		Theme.equipmentReceipt(action,fields,result)
		data=result;render()
		if action=="Inspect" and result.Inspected then
			task.defer(function() if gui.Enabled and data==result then scroll.CanvasPosition=Vector2.new(0,math.max(0,scroll.AbsoluteCanvasSize.Y-scroll.AbsoluteWindowSize.Y)) end end)
		end
	else render();info.Text="Connection failed" end
end
local function choose(item)
	selected=item.Id
	info.Text=definitions[item.DefinitionId].Name.."  |  Condition "..math.round(item.Condition).."%  |  "..item.Quantity.." unit(s)"
end
slotAction.Event:Connect(function(slot)
	if busy or drag or not data or not gui.Enabled then return end
	local item=find(selected)
	if item and wearableSlot(item)==slot then
		request("Equip",{Id=item.Id,Slot=slot})
	elseif data.Equipped and data.Equipped[slot] then
		request("Unequip",{Slot=slot})
	else
		info.Text="Select a matching clothing item first"
	end
end)
local tiles={}
local sweep
local touchPan
local TOUCH_SCROLL_SENSITIVITY=2.0
local lastTransferAt=0
local GuiService=game:GetService("GuiService")
local cells={}
local shaded={}
local function resetShading()
	for _,cell in ipairs(shaded) do cell.BackgroundColor3=Theme.Cell end
	table.clear(shaded)
end
local RunService=game:GetService("RunService")
local function point(input)
	-- InputObject.Position and GuiObject.AbsolutePosition share Core UI safe-inset coordinates.
	return Vector2.new(input.Position.X,input.Position.Y)
end
local function dimensions(item,rotated)
	local d=definitions[item.DefinitionId]
	return rotated and d.Height or d.Width,rotated and d.Width or d.Height
end
local function clothingTarget(item,position)
	local slot=wearableSlot(item)
	local gear=slot and equipmentButtons[slot]
	if gear and gear.Parent and gear.Visible then
		local a,b=gear.AbsolutePosition,gear.AbsolutePosition+gear.AbsoluteSize
		local sa,sb=scroll.AbsolutePosition,scroll.AbsolutePosition+scroll.AbsoluteSize
		if position.X>=a.X and position.X<b.X and position.Y>=a.Y and position.Y<b.Y and position.X>=sa.X and position.X<sb.X and position.Y>=sa.Y and position.Y<sb.Y then return slot end
	end
	local overlay=pg:FindFirstChild("SMClothingOverlay")
	local target=slot and overlay and overlay.Enabled and overlay:FindFirstChild("ClothingSlot_"..slot,true)
	if target then
		local a=target.AbsolutePosition
		local b=a+target.AbsoluteSize
		if position.X>=a.X and position.X<=b.X and position.Y>=a.Y and position.Y<=b.Y then return slot end
	end
end
local function inside(object,p)
	local a,b=object.AbsolutePosition,object.AbsolutePosition+object.AbsoluteSize
	return p.X>=a.X and p.X<b.X and p.Y>=a.Y and p.Y<b.Y
end
local function stopSweep()
	sweep=nil
	if not drag then scroll.ScrollingEnabled=canScroll() end
end
local function shiftHeld()
	return UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift)
end
local function cursorPoint()
	local inset=GuiService:GetGuiInset()
	return UIS:GetMouseLocation()-inset
end
local function queueSweep(p)
	local state=sweep
	if not state or state.Released or not gui.Enabled or not inside(scroll,p) then return end
	for id,tile in pairs(tiles) do
		local item,source=find(id)
		if item and tile.Visible and not state.Seen[id] and inside(tile,p) then
			if not state.Source then state.Source=source.Id end
			if source.Id==state.Source then
				state.Seen[id]=true
				table.insert(state.Queue,id)
			end
			break
		end
	end
end
local function startSweep(p)
	if drag or dialog or not gui.Enabled then return end
	clearMenus()
	sweep={Seen={},Queue={}}
	queueSweep(p)
end
local function hotbarTarget(p)
	for i,b in ipairs(hotSlots) do
		if inside(b,p) then return i end
	end
end
local hotGesture
local function refreshHotbar()
	for i,b in ipairs(hotSlots) do
		local id=data and data.Hotbar and data.Hotbar[tostring(i)]
		local item=id and find(id)
		b.Text=Bind.label(Bind.Quick[i]).."\n"..(item and definitions[item.DefinitionId].Name or "+")
		b.BackgroundColor3=item and (data.HeldItem==id and Theme.Active or Theme.Tile) or Theme.Button
	end
end
for i,b in ipairs(hotSlots) do
	b.InputBegan:Connect(function(input)
		if busy or drag or dialog or context or hotGesture then return end
		local id=data and data.Hotbar and data.Hotbar[tostring(i)]
		if input.UserInputType==Enum.UserInputType.MouseButton2 then
			if id and id~="" then request("ClearHotbar",{Slot=i}) end
		elseif input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
			hotGesture={Input=input,Slot=i,Start=point(input),Time=os.clock()}
		end
	end)
end
UIS.InputEnded:Connect(function(input)
	local g=hotGesture
	if not g or input~=g.Input then return end
	hotGesture=nil
	if not gui.Enabled or busy or input.UserInputState==Enum.UserInputState.Cancel then return end
	local p=point(input)
	local target=hotbarTarget(p)
	local id=data and data.Hotbar and data.Hotbar[tostring(g.Slot)]
	if target and target~=g.Slot and (p-g.Start).Magnitude>8 then
		request("SwapHotbar",{Slot=g.Slot,Target=target})
	elseif target==g.Slot and input.UserInputType==Enum.UserInputType.Touch and os.clock()-g.Time>=.45 and id and id~="" then
		request("ClearHotbar",{Slot=g.Slot})
	elseif target==g.Slot and (p-g.Start).Magnitude<=8 then
		if id and id~="" then
			selected=nil
			request("ClearHotbar",{Slot=g.Slot})
		else
			local item,source=find(selected)
			if item and definitions[item.DefinitionId].HoldType and (source==data or source==data.Backpack) then
				request("AssignHotbar",{Slot=g.Slot,Id=item.Id})
			end
		end
	end
end)
local function worldDropTarget(p)
	if hotbarTarget(p) then return false end
	if not inside(shade,p) or inside(panel,p) then return false end
	local overlay=pg:FindFirstChild("SMClothingOverlay")
	if overlay and overlay.Enabled then
		for _,object in ipairs(overlay:GetDescendants()) do
			if object:IsA("GuiButton") and object.Visible and inside(object,p) then return false end
		end
	end
	return true
end
local function holsterTarget(p)
	local b=equipmentButtons.Holster
	return data and data.Holster and b and inside(scroll,p) and inside(b,p)
end
local function slingTarget(p)
	local b=equipmentButtons.Sling
	return data and data.Sling and b and inside(scroll,p) and inside(b,p)
end
local function armorTarget(p)
	local b=equipmentButtons.Armor
	return data and data.Armor and b and inside(scroll,p) and inside(b,p)
end
local function candidate()
	local item=find(drag.Id)
	local w,h=dimensions(item,drag.Rotated)
	if not inside(scroll,drag.Position) then
		return worldDropTarget(drag.Position) and "Drop" or "Outside",1,1,w,h
	end
	local dest,targetGrid
	for _,section in ipairs(sections) do
		if inside(section.Grid,drag.Position) then dest=section.Data;targetGrid=section.Grid;break end
	end
	if not dest then return "Outside",1,1,w,h end
	if dest.Kind=="PistolHolster" and definitions[item.DefinitionId].HoldType=="Pistol" then
		return "Sidearm",1,1,2,1,nil,dest.Id
	end
	if w>dest.Width or h>dest.Height or (dest~=data and definitions[item.DefinitionId].ContainerType) then return "Invalid",1,1,w,h,nil,dest.Id end
	local size=Vector2.new(targetGrid.AbsoluteSize.X/dest.Width,targetGrid.AbsoluteSize.Y/dest.Height)
	local pointer=drag.Position-targetGrid.AbsolutePosition
	local px,py=math.floor(pointer.X/size.X)+1,math.floor(pointer.Y/size.Y)+1
	local x=math.clamp(math.floor(pointer.X/size.X-(w-1)/2)+1,1,dest.Width-w+1)
	local y=math.clamp(math.floor(pointer.Y/size.Y-(h-1)/2)+1,1,dest.Height-h+1)
	if dest.Kind=="PlateCarrier" or dest.Kind=="AdvancedPlateCarrier" then
		if not definitions[item.DefinitionId].PlateType or drag.Rotated then return "Invalid",x,y,w,h,nil,dest.Id end
		x=dest.Width==2 and 1 or (px<=2 and 1 or 3);y=1
	end
	for _,other in ipairs(dest.Items) do
		if other.Id~=item.Id then
			local ow,oh=dimensions(other,other.Rotated)
			if dest==data and definitions[other.DefinitionId].ContainerType and not definitions[item.DefinitionId].ContainerType and px>=other.X and px<other.X+ow and py>=other.Y and py<other.Y+oh then
				return "Store",other.X,other.Y,ow,oh,other.Id,dest.Id
			end
			if px>=other.X and px<other.X+ow and py>=other.Y and py<other.Y+oh and other.DefinitionId==item.DefinitionId and other.Condition==item.Condition and other.Quantity<definitions[item.DefinitionId].MaxStack then
				return "Merge",other.X,other.Y,ow,oh,other.Id,dest.Id
			end
		end
	end
	for _,other in ipairs(dest.Items) do
		if other.Id~=item.Id then
			local ow,oh=dimensions(other,other.Rotated)
			if x<other.X+ow and x+w>other.X and y<other.Y+oh and y+h>other.Y then return "Invalid",x,y,w,h,nil,dest.Id end
		end
	end
	return "Move",x,y,w,h,nil,dest.Id
end
local function beginDrag(item,input)
	if busy or drag then return end
	if input.UserInputType==Enum.UserInputType.Touch and touchPan and touchPan.Input~=input then return end
	stopSweep()
	if dialog then return end
	clearMenus()
	choose(item)
	local p=point(input)
	local tile=tiles[item.Id]
	if not tile then return end
	if input.UserInputType==Enum.UserInputType.Touch then touchPan=nil;scroll.ScrollingEnabled=false end
	drag={Id=item.Id,Input=input,StartedAt=os.clock(),Touch=input.UserInputType==Enum.UserInputType.Touch,StartCanvas=scroll.CanvasPosition,Start=p,Position=p,Rotated=item.Rotated,Tile=tile,Active=false,OriginalPosition=tile.Position,OriginalSize=tile.Size,OriginalColor=tile.BackgroundColor3,OriginalZ=tile.ZIndex}
end
local function clearDrag(pending)
	resetShading()
	if drag and drag.Ghost then drag.Ghost:Destroy() end
	scroll.ScrollingEnabled=canScroll()
	if drag and drag.Tile and drag.Tile.Parent then
		local tile=drag.Tile
		tile.AnchorPoint=Vector2.zero
		tile.Position=drag.OriginalPosition
		tile.Size=drag.OriginalSize
		tile.BackgroundColor3=drag.OriginalColor
		tile.ZIndex=drag.OriginalZ
		tile.Visible=not pending
	end
	drag=nil
end
local function updateDrag()
	if not drag then return end
	local item=find(drag.Id)
	if not item then clearDrag();return end
	drag.Active=true
	local action,x,y,w,h,target,dest=candidate()
	local tile=drag.Tile
	local dw,dh=dimensions(item,drag.Rotated)
	do
		scroll.ScrollingEnabled=false
		if not drag.Ghost then
			drag.Ghost=tile:Clone()
			drag.Ghost.Parent=shade
			drag.Ghost.Active=false
			drag.Ghost.ZIndex=30
		end
		tile.Visible=false
		local ghost=drag.Ghost
		ghost.AnchorPoint=Vector2.new(.5,.5)
		ghost.Size=UDim2.fromOffset((dw*cellW-3)*scale.Scale,(dh*cellH-3)*scale.Scale)
		ghost.TextSize=math.max(8,math.round(12*scale.Scale))
		local p=drag.Position-shade.AbsolutePosition
		local half=ghost.AbsoluteSize/2
		ghost.Position=UDim2.fromOffset(math.clamp(p.X,half.X,math.max(half.X,shade.AbsoluteSize.X-half.X)),math.clamp(p.Y,half.Y,math.max(half.Y,shade.AbsoluteSize.Y-half.Y)))
	end
	local hotSlot=hotbarTarget(drag.Position)
	if hotSlot then
		local _,source=find(item.Id)
		info.Text=(source==data.Holster or source==data.Sling) and "Use dedicated weapon control" or (definitions[item.DefinitionId].HoldType and ("Assign to slot "..hotSlot) or "Item cannot be assigned")
	elseif armorTarget(drag.Position) and definitions[item.DefinitionId].PlateType then
		info.Text="Release to install armor plate"
	elseif slingTarget(drag.Position) and definitions[item.DefinitionId].HoldType=="Rifle" then
		info.Text="Release to store primary"
	elseif holsterTarget(drag.Position) and definitions[item.DefinitionId].HoldType=="Pistol" then
		info.Text=data.Holster.Items[1] and "Release to swap sidearms" or "Release to store sidearm"
	elseif action=="Sidearm" then
		info.Text="Release to store or swap sidearm"
	elseif clothingTarget(item,drag.Position) then
		info.Text="Release to equip "..definitions[item.DefinitionId].Name
	elseif action=="Drop" then
		info.Text="Release to drop on ground"
	elseif action=="Store" then
		info.Text="Release to store inside bag"
	elseif action=="Merge" then
		info.Text="Release to merge stacks"
	elseif action=="Outside" then
		info.Text="Outside storage | Release to cancel"
	elseif action=="Invalid" then
		info.Text="Cannot place item here"
	else
		info.Text=definitions[item.DefinitionId].Name.."  |  Release to place"
	end
end
local function menuButton(parent,label,y,enabled)
	local b=button(parent,label,UDim2.fromOffset(4,y),UDim2.new(1,-8,0,mobile() and 44 or 32))
	b.ZIndex=42
	b.AutoButtonColor=enabled
	b.Active=enabled
	b.TextColor3=enabled and Color3.fromRGB(235,235,235) or Color3.fromRGB(105,105,105)
	return b
end
local function splitPrompt(item)
	clearMenus()
	showClothing(false)
	dialog=new("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.45,Active=true,ZIndex=50})
	local card=new("Frame",dialog,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(280,186),BackgroundColor3=Theme.Panel,BorderSizePixel=0,ZIndex=51})
	local heading=new("TextLabel",card,{Position=UDim2.fromOffset(12,8),Size=UDim2.fromOffset(256,32),BackgroundTransparency=1,Text="Split "..definitions[item.DefinitionId].Name,TextColor3=Color3.new(1,1,1),TextSize=16,ZIndex=52})
	local amount=new("TextBox",card,{Position=UDim2.fromOffset(16,48),Size=UDim2.fromOffset(248,44),BackgroundColor3=Theme.Cell,TextColor3=Color3.new(1,1,1),Text=tostring(math.floor(item.Quantity/2)),TextSize=20,ClearTextOnFocus=false,ZIndex=52})
	local hint=new("TextLabel",card,{Position=UDim2.fromOffset(12,95),Size=UDim2.fromOffset(256,22),BackgroundTransparency=1,Text="Enter 1–"..(item.Quantity-1),TextColor3=Color3.fromRGB(170,170,170),TextSize=13,ZIndex=52})
	local yes=button(card,"Yes",UDim2.fromOffset(16,126),UDim2.fromOffset(120,44))
	local cancel=button(card,"Cancel",UDim2.fromOffset(144,126),UDim2.fromOffset(120,44))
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
	local viewport=shade.AbsoluteSize
	local isBag=definitions[item.DefinitionId].ContainerType~=nil
	local step=mobile() and 48 or 36
	local menuWidth=mobile() and 184 or 148
	local _,source=find(item.Id)
	local holdable=definitions[item.DefinitionId].HoldType~=nil
	local dedicated=source==data.Holster or source==data.Sling
	local menuHeight=4+step*(holdable and (dedicated and 4 or 5) or (isBag and 4 or 3))
	pos=pos-shade.AbsolutePosition
	if mobile() then pos=pos-Vector2.new(menuWidth/2,menuHeight/2) end
	context=new("Frame",gui,{Position=UDim2.fromOffset(math.clamp(pos.X,0,math.max(0,viewport.X-menuWidth)),math.clamp(pos.Y,0,math.max(0,viewport.Y-menuHeight))),Size=UDim2.fromOffset(menuWidth,menuHeight),BackgroundColor3=Theme.Panel,BorderSizePixel=0,ZIndex=41,Active=true})
	local wearable=wearableSlot(item)
	local split=menuButton(context,wearable and "Equip" or "Split",4,wearable~=nil or item.Quantity>1)
	local drop=menuButton(context,"Drop",4+step,true)
	local transfer=menuButton(context,"Transfer",4+step*2,multiple()~=nil)
	if multiple() then transfer.Activated:Connect(function() clearMenus();request("QuickTransfer",{Id=item.Id}) end) end
	if holdable then
		local draw=menuButton(context,data.HeldItem==item.Id and "Holster" or "Hold",4+step*3,true)
		draw.Activated:Connect(function() clearMenus();request("Draw",{Id=item.Id}) end)
		if not dedicated then
			local assign=menuButton(context,"Assign hotbar",4+step*4,true)
			assign.Activated:Connect(function()
				clearMenus();showClothing(false)
				dialog=new("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundTransparency=.5,BackgroundColor3=Color3.new(0,0,0),Active=true,ZIndex=50})
				local card=new("Frame",dialog,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(280,144),BackgroundColor3=Theme.Panel,ZIndex=51})
				new("TextLabel",card,{Text="Assign "..definitions[item.DefinitionId].Name,Size=UDim2.new(1,0,0,36),BackgroundTransparency=1,TextColor3=Theme.Text,TextSize=14,ZIndex=52})
				for i=1,5 do
					local b=button(card,Bind.label(Bind.Quick[i]),UDim2.fromOffset(8+(i-1)*54,40),UDim2.fromOffset(48,44));b.ZIndex=52
					b.Activated:Connect(function() clearMenus();request("AssignHotbar",{Id=item.Id,Slot=i}) end)
				end
				local cancel=button(card,"Cancel",UDim2.fromOffset(8,92),UDim2.fromOffset(264,44));cancel.ZIndex=52;cancel.Activated:Connect(clearMenus)
			end)
		end
	end
	if isBag then
		local inspect=menuButton(context,"Open",4+step*3,true)
		inspect.Activated:Connect(function() clearMenus();request("Inspect",{Id=item.Id}) end)
	end
	if wearable then
		split.Activated:Connect(function() clearMenus();request("Equip",{Id=item.Id,Slot=wearable}) end)
	elseif item.Quantity>1 then split.Activated:Connect(function() splitPrompt(item) end) end
	drop.Activated:Connect(function() clearMenus();request("Drop",{Id=item.Id}) end)
end
local function holsterActions(storage,y,equipped)
		local h=mobile() and math.max(cellH,44/scale.Scale) or cellH
		local x=storage.Width*cellW+8
		local width=(data.Width*cellW-x-8)/2
		local stored=storage.Items[1]
		if stored then
			local remove=button(scroll,"Remove",UDim2.fromOffset(x,y),UDim2.fromOffset(width,h-2))
			remove.Activated:Connect(function()
				if busy or drag then return end
				selected=nil
				request("QuickTransfer",{Id=stored.Id})
			end)
		end
		if not storage.Ground then
			local toggle=button(scroll,equipped and "Unequip" or "Equip",UDim2.fromOffset(x+width+8,y),UDim2.fromOffset(width,h-2))
			toggle.Activated:Connect(function()
				if busy or drag then return end
				selected=nil
				request(equipped and "Unequip" or "Equip",{Slot="Holster",Id=storage.BagId})
			end)
		end
		return h
end
local function drawSection(targetGrid,section)
	table.insert(sections,{Grid=targetGrid,Data=section})
	local lines=new("Frame",targetGrid,{Name="GridLines",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=2})
	local lineColor=Color3.fromRGB(12,16,13)
	for x=1,section.Width-1 do
		new("Frame",lines,{Name="Vertical",AnchorPoint=Vector2.new(.5,0),Position=UDim2.fromScale(x/section.Width,0),Size=UDim2.fromScale(.004,1),BackgroundColor3=lineColor,BorderSizePixel=0,ZIndex=2})
	end
	for y=1,section.Height-1 do
		new("Frame",lines,{Name="Horizontal",AnchorPoint=Vector2.new(0,.5),Position=UDim2.fromScale(0,y/section.Height),Size=UDim2.fromScale(1,.004),BackgroundColor3=lineColor,BorderSizePixel=0,ZIndex=2})
	end
	resizeGridLines(targetGrid)
	for _,item in ipairs(section.Items) do
		local d=definitions[item.DefinitionId]
		local w,h=dimensions(item,item.Rotated)
		-- Passive label with explicit input handling: no native button hover/press tint.
		local tile=new("TextLabel",targetGrid,{
			Text=d.Name..(item.Quantity>1 and "\n×"..item.Quantity or ""),
			Position=UDim2.fromOffset((item.X-1)*cellW+1,(item.Y-1)*cellH+1),
			Size=UDim2.fromOffset(w*cellW-3,h*cellH-3),
			BackgroundColor3=Theme.Tile,BorderSizePixel=0,
			TextColor3=Theme.Text,Font=Enum.Font.GothamMedium,TextSize=12,
			Active=true,Selectable=false
		})
		tiles[item.Id]=tile
		tile.ZIndex=3;tile.TextWrapped=true;tile.TextSize=12;tile.BackgroundColor3=Theme.Tile
		new("UICorner",tile,{CornerRadius=UDim.new(0,3)})
		new("UIStroke",tile,{Color=Theme.Line,Thickness=1,Transparency=.35,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
		for i=1,5 do
			if data.Hotbar and data.Hotbar[tostring(i)]==item.Id then
				new("TextLabel",tile,{Text=Bind.label(Bind.Quick[i]),Position=UDim2.new(1,-18,0,2),Size=UDim2.fromOffset(16,16),BackgroundColor3=Theme.Active,TextColor3=Theme.Text,TextSize=10,ZIndex=4})
			end
		end
		tile.InputBegan:Connect(function(input)
			if input.UserInputType==Enum.UserInputType.MouseButton1 and (UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift)) then
				-- Global input handler owns the gesture; never depend on tile lifetime.
			elseif input.UserInputType==Enum.UserInputType.Touch and quickMode then
				if not sweep or sweep.Released then
					startSweep(point(input));if sweep then sweep.Touch=input;scroll.ScrollingEnabled=false end
				end
			elseif input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then beginDrag(item,input)
			elseif input.UserInputType==Enum.UserInputType.MouseButton2 then openMenu(item,point(input)) end
		end)
	end
end
render=function()
	clearDrag();clearMenus()
	table.clear(tiles);table.clear(cells);table.clear(sections);table.clear(equipmentButtons)
	for _,child in ipairs(scroll:GetChildren()) do if child~=grid then child:Destroy() end end
	for _,child in ipairs(grid:GetChildren()) do child:Destroy() end
	if not data then return end
	local bag=data.Backpack
	local inspected=data.Inspected
	status.Text=string.format("PERSONAL STORAGE   |   %.2f kg   |   %d x %d",data.Weight,data.Width,data.Height)
	grid.Position=UDim2.fromOffset(0,0)
	grid.Size=UDim2.fromOffset(data.Width*cellW,data.Height*cellH)
	drawSection(grid,data)
	local total=data.Height*cellH
	local gap=mobile() and math.max(8,6/scale.Scale) or 8
	local height=mobile() and math.max(62,44/scale.Scale) or 62
	new("TextLabel",scroll,{Position=UDim2.fromOffset(0,total+gap),Size=UDim2.fromOffset(480,22),BackgroundTransparency=1,Text="EQUIPMENT",TextColor3=Theme.Muted,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left})
	for i,slot in ipairs(equipmentOrder) do
		local equipped=data.Equipped and data.Equipped[slot]
		local b=button(scroll,"",UDim2.fromOffset((i-1)*161,total+gap+22+gap),UDim2.fromOffset(157,height))
		b.Name="EquipmentSlot_"..slot
		b.AutoButtonColor=false
		b.BackgroundColor3=equipped and Theme.Tile or Theme.Cell
		new("UICorner",b,{CornerRadius=UDim.new(0,3)})
		new("UIStroke",b,{Color=Theme.Line,Transparency=equipped and .25 or .55,Thickness=1})
		new("TextLabel",b,{Position=UDim2.fromOffset(5,4),Size=UDim2.new(1,-10,0,16),BackgroundTransparency=1,Text=string.upper(slot),TextColor3=Theme.Muted,TextSize=10,Font=Enum.Font.GothamMedium,TextXAlignment=Enum.TextXAlignment.Left})
		new("TextLabel",b,{Position=UDim2.fromOffset(5,22),Size=UDim2.new(1,-10,1,-26),BackgroundTransparency=1,Text=equipped and definitions[equipped.DefinitionId].Name or "+",TextColor3=equipped and Theme.Text or Theme.Muted,TextSize=equipped and 12 or 20,TextWrapped=true,Font=Enum.Font.GothamMedium})
		equipmentButtons[slot]=b
		b.Activated:Connect(function()
			if busy or drag or dialog or context then return end
			if equipped then
				local item,source=find(selected)
				if slot=="Armor" and item and definitions[item.DefinitionId].PlateType and data.Armor and #data.Armor.Items<math.floor(data.Armor.Width/2) then request("InstallPlate",{Id=item.Id});return end
				if slot=="Sling" and item and definitions[item.DefinitionId].HoldType=="Rifle" and not (data.Sling and data.Sling.Items[1]) then request("StoreInSling",{Id=item.Id});return end
				if slot=="Holster" and item and definitions[item.DefinitionId].HoldType=="Pistol" and source~=data.Holster then request("StoreInHolster",{Id=item.Id});return end
				if slot=="Holster" then
					for _,section in ipairs(sections) do
						if section.Data==data.Holster then
							local y=scroll.CanvasPosition.Y+section.Grid.AbsolutePosition.Y-scroll.AbsolutePosition.Y-52*scale.Scale
							scroll.CanvasPosition=Vector2.new(0,math.max(0,y))
						end
					end
					selected=nil
					return
				end
				selected=nil;request("Unequip",{Slot=slot});return
			end
			local item,source=find(selected)
			if item and source==data and wearableSlot(item)==slot then request("Equip",{Id=item.Id,Slot=slot})
			else info.Text="Select matching equipment or drag it here" end
		end)
	end
	total+=gap+22+gap+height+gap
	if data.Armor then
		local storage=data.Armor
		new("TextLabel",scroll,{Position=UDim2.fromOffset(0,total+8),Size=UDim2.fromOffset(470,26),BackgroundTransparency=1,Text=string.format("ARMOR PLATES   |   %d/%d   |   %.2f kg",#storage.Items,math.floor(storage.Width/2),storage.Weight),TextColor3=Theme.Muted,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left})
		for i,name in ipairs(storage.Width==2 and {"FRONT"} or {"FRONT","REAR"}) do
			local plate
			for _,item in ipairs(storage.Items) do if item.X==1+(i-1)*2 then plate=item;break end end
			new("TextLabel",scroll,{Position=UDim2.fromOffset((i-1)*2*cellW,total+36),Size=UDim2.fromOffset(2*cellW,20),BackgroundTransparency=1,Text=name.."  "..(plate and math.round(plate.Condition).."%" or "EMPTY"),TextColor3=Theme.Muted,TextSize=11})
		end
		local g=new("Frame",scroll,{Position=UDim2.fromOffset(0,total+60),Size=UDim2.fromOffset(storage.Width*cellW,storage.Height*cellH),BackgroundColor3=Theme.Cell,BorderSizePixel=0,Active=true,ClipsDescendants=true})
		g:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() resizeGridLines(g) end)
		drawSection(g,storage)
		total+=60+storage.Height*cellH
	end
	if data.Holster then
		local storage=data.Holster
		new("TextLabel",scroll,{Position=UDim2.fromOffset(0,total+8),Size=UDim2.fromOffset(470,26),BackgroundTransparency=1,Text="HOLSTER STORAGE   |   "..(storage.Items[1] and "SIDEARM READY" or "EMPTY"),TextColor3=Theme.Muted,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left})
		local g=new("Frame",scroll,{Position=UDim2.fromOffset(0,total+44),Size=UDim2.fromOffset(storage.Width*cellW,storage.Height*cellH),BackgroundColor3=Theme.Cell,BorderSizePixel=0,Active=true,ClipsDescendants=true})
		g:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() resizeGridLines(g) end)
		drawSection(g,storage)
		total+=44+holsterActions(storage,total+44,true)
	end
	if data.Sling then
		local storage=data.Sling
		new("TextLabel",scroll,{Position=UDim2.fromOffset(0,total+8),Size=UDim2.fromOffset(470,26),BackgroundTransparency=1,Text="SLING STORAGE   |   "..(storage.Items[1] and "PRIMARY READY" or "EMPTY"),TextColor3=Theme.Muted,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left})
		local g=new("Frame",scroll,{Position=UDim2.fromOffset(0,total+44),Size=UDim2.fromOffset(storage.Width*cellW,storage.Height*cellH),BackgroundColor3=Theme.Cell,BorderSizePixel=0,Active=true,ClipsDescendants=true})
		g:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() resizeGridLines(g) end)
		drawSection(g,storage)
		total+=44+storage.Height*cellH
	end
	if bag then
		new("TextLabel",scroll,{Position=UDim2.fromOffset(0,total+8),Size=UDim2.fromOffset(470,26),BackgroundTransparency=1,Text=string.format("BACKPACK   |   %.2f kg   |   %d x %d",bag.Weight,bag.Width,bag.Height),TextColor3=Theme.Muted,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left})
		bagGrid=new("Frame",scroll,{Position=UDim2.fromOffset(0,total+44),Size=UDim2.fromOffset(bag.Width*cellW,bag.Height*cellH),BackgroundColor3=Theme.Cell,BorderSizePixel=0,ClipsDescendants=true,Active=true})
		bagGrid:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if bagGrid then resizeGridLines(bagGrid) end end)
		drawSection(bagGrid,bag)
		total+=44+bag.Height*cellH
	else
		bagGrid=nil
	end
	if inspected then
		supplyY=total*scale.Scale
		local title=inspected.Kind=="Arsenal" and "ARSENAL SUPPLY CRATE" or (inspected.Kind=="PlateCarrier" or inspected.Kind=="AdvancedPlateCarrier") and "OPEN ARMOR CARRIER" or inspected.Kind=="RifleSling" and "OPEN SLING" or inspected.Kind=="PistolHolster" and "OPEN HOLSTER" or (inspected.Ground and "GROUND BAG" or "OPEN BAG")
		local inspectHeader=mobile() and math.max(44,44/scale.Scale+20) or 44
		new("TextLabel",scroll,{Position=UDim2.fromOffset(0,total+8),Size=UDim2.fromOffset(math.max(80,data.Width*cellW-(mobile() and 44/scale.Scale or 32)-8),26),BackgroundTransparency=1,Text=string.format("%s   |   %.2f kg   |   %d x %d",title,inspected.Weight,inspected.Width,inspected.Height),TextColor3=Theme.Muted,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left})
		local dismissWidth=mobile() and 44/scale.Scale or 32
		local dismiss=button(scroll,"X",UDim2.fromOffset(data.Width*cellW-dismissWidth,total+8),UDim2.fromOffset(dismissWidth,mobile() and 44/scale.Scale or 26))
		Theme.Icon(dismiss,"Close")
		dismiss.Activated:Connect(function() request("CloseInspect",{}) end)
		local g=new("Frame",scroll,{Position=UDim2.fromOffset(0,total+inspectHeader),Size=UDim2.fromOffset(inspected.Width*cellW,inspected.Height*cellH),BackgroundColor3=Theme.Cell,BorderSizePixel=0,ClipsDescendants=true,Active=true})
		g:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() resizeGridLines(g) end)
		drawSection(g,inspected)
		total+=inspectHeader+(inspected.Kind=="PistolHolster" and holsterActions(inspected,total+inspectHeader,false) or inspected.Height*cellH)
	end
	scroll.CanvasSize=UDim2.fromOffset(0,total)
	scroll.ScrollingEnabled=true
	if sweep and sweep.Touch and not sweep.Released then scroll.ScrollingEnabled=false end
	refreshHotbar()
	refreshTouchControls()
	if not find(selected) then selected=nil end
	if data.Error then info.Text=data.Error elseif selected then choose(find(selected)) else info.Text="Select or drag an item" end
end
UIS.InputChanged:Connect(function(input)
	if sweep and not sweep.Released and (input==sweep.Touch or (not sweep.Touch and input.UserInputType==Enum.UserInputType.MouseMovement)) then queueSweep(point(input)) end
	if touchPan and input==touchPan.Input then
		local delta=point(input)-touchPan.Start
		local maxY=math.max(0,scroll.AbsoluteCanvasSize.Y-scroll.AbsoluteWindowSize.Y)
		scroll.CanvasPosition=Vector2.new(0,math.clamp(touchPan.Canvas.Y-delta.Y*TOUCH_SCROLL_SENSITIVITY,0,maxY))
		return
	end
	if not drag then return end
	if input.UserInputType==Enum.UserInputType.MouseWheel and gui.Enabled and drag.Active and canScroll() then
		local old=scroll.CanvasPosition
		local maxY=math.max(0,scroll.AbsoluteCanvasSize.Y-scroll.AbsoluteWindowSize.Y)
		scroll.CanvasPosition=Vector2.new(old.X,math.clamp(old.Y-input.Position.Z*120*scale.Scale,0,maxY))
		updateDrag()
		return
	end
	if input==drag.Input or input.UserInputType==Enum.UserInputType.MouseMovement and drag.Input.UserInputType==Enum.UserInputType.MouseButton1 then
		drag.Position=point(input)
		local delta=drag.Position-drag.Start
		if drag.Touch and not drag.Active then
			if drag.Scrolling or (canScroll() and not drag.Held and math.abs(delta.Y)>=8 and math.abs(delta.Y)>=math.abs(delta.X)) then
				drag.Scrolling=true
				scroll.ScrollingEnabled=false
				local maxY=math.max(0,scroll.AbsoluteCanvasSize.Y-scroll.AbsoluteWindowSize.Y)
				scroll.CanvasPosition=Vector2.new(0,math.clamp(drag.StartCanvas.Y-delta.Y*TOUCH_SCROLL_SENSITIVITY,0,maxY))
				return
			end
		end
		if drag.Touch and not drag.Active then
			-- Ignore small finger jitter; holding still arms vertical item dragging.
			if not drag.Held and delta.Magnitude<14 then return end
		end
		if drag.Active or delta.Magnitude>(drag.Touch and 8 or 6) then updateDrag() end
	end
end)
UIS.InputEnded:Connect(function(input)
	if touchPan and input==touchPan.Input then touchPan=nil;scroll.ScrollingEnabled=canScroll() end
	if sweep and input==sweep.Touch then sweep.Released=true;scroll.ScrollingEnabled=canScroll() end
	if (not sweep or not sweep.Touch) and (input.UserInputType==Enum.UserInputType.MouseButton1 or ((input.KeyCode==Enum.KeyCode.LeftShift or input.KeyCode==Enum.KeyCode.RightShift) and not shiftHeld())) then
		if sweep then sweep.Released=true end
	end
	if not drag or input~=drag.Input and not (input.UserInputType==Enum.UserInputType.MouseButton1 and drag.Input.UserInputType==Enum.UserInputType.MouseButton1) then return end
	drag.Position=point(input)
	local d=drag
	if input.UserInputState==Enum.UserInputState.Cancel or d.Scrolling then clearDrag();return end
	if not gui.Enabled or not d.Active then
		local item,source=find(d.Id)
		if gui.Enabled and item and (d.Position-d.Start).Magnitude<=(d.Touch and 10 or 6) then
			local slot=wearableSlot(item)
			-- Tap for details. A stationary hold keeps the dedicated quick actions below.
			if d.Touch and os.clock()-d.StartedAt<.45 then
				clearDrag()
				openMenu(item,d.Position)
				return
			end
			if data.Armor and source==data.Armor then
				clearDrag();request("RemovePlate",{Id=d.Id});return
			end
			if definitions[item.DefinitionId].PlateType and data.Armor and #data.Armor.Items<math.floor(data.Armor.Width/2) and (source==data or source==data.Backpack) then
				clearDrag();request("InstallPlate",{Id=d.Id});return
			end
			if data.Sling and source==data.Sling then
				clearDrag()
				request("RemoveFromSling",{Id=d.Id})
				return
			end
			if data.Holster and source==data.Holster then
				clearDrag()
				selected=nil;request("QuickTransfer",{Id=d.Id})
				return
			end
			if source==data and slot=="Holster" then
				clearDrag();selected=nil;request("Inspect",{Id=d.Id});return
			end
			if data.Inspected and data.Inspected.Kind=="PistolHolster" and source==data.Inspected then
				clearDrag();selected=nil;request("QuickTransfer",{Id=d.Id});return
			end
			if definitions[item.DefinitionId].HoldType=="Rifle" and data.Sling and not data.Sling.Items[1] and (source==data or source==data.Backpack) then
				clearDrag()
				request("StoreInSling",{Id=d.Id})
				return
			end
			if definitions[item.DefinitionId].HoldType=="Pistol" and (data.Holster or (data.Inspected and data.Inspected.Kind=="PistolHolster")) and (source==data or source==data.Backpack) then
				clearDrag();selected=nil
				local target=data.Inspected and data.Inspected.Kind=="PistolHolster" and data.Inspected.Id or nil
				request("StoreInHolster",{Id=d.Id,Container=target})
				return
			end
			if slot and source==data then
				clearDrag(true)
				request("Equip",{Id=d.Id,Slot=slot})
				return
			elseif slot then
				clearDrag()
				info.Text="Move wearable to personal storage to equip"
				return
			end
		end
		clearDrag()
		return
	end
	local action,x,y,_,_,target,dest=candidate()
	local item=find(d.Id)
	local hotSlot=hotbarTarget(d.Position)
	if hotSlot then
		clearDrag()
		local _,source=find(d.Id)
		if source==data.Holster or source==data.Sling then info.Text="Use dedicated weapon control"
		elseif item and definitions[item.DefinitionId].HoldType then request("AssignHotbar",{Id=d.Id,Slot=hotSlot}) else info.Text="Item cannot be assigned" end
		return
	end
	if item and armorTarget(d.Position) and definitions[item.DefinitionId].PlateType then
		clearDrag();request("InstallPlate",{Id=d.Id});return
	end
	if item and slingTarget(d.Position) and definitions[item.DefinitionId].HoldType=="Rifle" then
		clearDrag();request("StoreInSling",{Id=d.Id});return
	end
	if item and holsterTarget(d.Position) and definitions[item.DefinitionId].HoldType=="Pistol" then
		clearDrag();request("StoreInHolster",{Id=d.Id});return
	end
	local slot=item and clothingTarget(item,d.Position)
	if slot then
		clearDrag(true)
		request("Equip",{Id=d.Id,Slot=slot})
		return
	end
	if action=="Drop" then
		clearDrag(true);request("Drop",{Id=d.Id});return
	end
	if action=="Sidearm" then
		clearDrag(true);selected=nil
		request("StoreInHolster",{Id=d.Id,Container=dest~= (data.Holster and data.Holster.Id) and dest or nil})
		return
	end
	if action=="Store" then
		clearDrag(true);request("StoreInBag",{Id=d.Id,Target=target});return
	end
	if action=="Merge" or action=="Move" then
		local item,source=find(d.Id)
		if action=="Move" and source.Id==dest and item.X==x and item.Y==y and item.Rotated==d.Rotated then clearDrag();choose(item);return end
		clearDrag(true)
		if action=="Merge" then request("Merge",{Id=d.Id,Target=target})
		else request("Move",{Id=d.Id,X=x,Y=y,Rotated=d.Rotated,Container=dest}) end
	else
		clearDrag()
		info.Text="Cannot place item here"
	end
end)
RunService.RenderStepped:Connect(function(dt)
	if drag and drag.Touch and not drag.Active and not drag.Scrolling and not drag.Held and os.clock()-drag.StartedAt>=.30 and (drag.Position-drag.Start).Magnitude<8 then
		drag.Held=true
	end
	if sweep and not sweep.Released and not sweep.Touch then
		if shiftHeld() and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then queueSweep(cursorPoint()) else sweep.Released=true end
	end
	if not gui.Enabled or not drag or not drag.Active or not canScroll() then return end
	local p=drag.Position
	local a,b=scroll.AbsolutePosition,scroll.AbsolutePosition+scroll.AbsoluteSize
	if p.X<a.X or p.X>b.X then return end
	local edge=math.min(48,scroll.AbsoluteSize.Y*.18)
	local direction=0
	if p.Y>=a.Y-edge and p.Y<a.Y+edge then direction=-1
	elseif p.Y>b.Y-edge and p.Y<=b.Y+edge then direction=1 end
	if direction==0 then return end
	local old=scroll.CanvasPosition
	local maxY=math.max(0,scroll.AbsoluteCanvasSize.Y-scroll.AbsoluteWindowSize.Y)
	scroll.CanvasPosition=Vector2.new(old.X,math.clamp(old.Y+direction*360*dt,0,maxY))
	if scroll.CanvasPosition~=old then updateDrag() end
end)
-- Serialize transfers against the latest server revision and the server's
-- 0.12 second mutation throttle. Finish queued hits after button release.
task.spawn(function()
	while true do
		task.wait(.03)
		local state=sweep
		if state then
			if not gui.Enabled then stopSweep()
			elseif not busy and not drag and not dialog and os.clock()-lastTransferAt>=.16 then
				local id=table.remove(state.Queue,1)
				if id then
					local item,source=find(id)
					if item and source.Id==state.Source then
						local tile=tiles[id]
						if tile then tile.Visible=false end
						choose(item)
						request("QuickTransfer",{Id=id})
						lastTransferAt=os.clock()
					end
				elseif state.Released then stopSweep() end
			end
		end
	end
end)
UIS.WindowFocusReleased:Connect(function() hotGesture=nil;touchPan=nil;stopSweep();clearDrag() end)
local function rotateItem()
	if dialog or busy then return end
	if drag then drag.Rotated=not drag.Rotated;drag.Key=nil;updateDrag();return end
	local item=find(selected)
	if item then request("Move",{Id=item.Id,X=item.X,Y=item.Y,Rotated=not item.Rotated}) end
end
rotate.Activated:Connect(rotateItem)
actions.Activated:Connect(function() local item=find(selected);if item then openMenu(item,actions.AbsolutePosition) end end)
quick.Activated:Connect(function()
	if drag or dialog then return end
	stopSweep();quickMode=not quickMode;refreshTouchControls()
	info.Text=quickMode and "Transfer mode | Tap or sweep items" or "Select or drag an item"
end)
local previewCamera
local function setOpen(open,initial)
	hotGesture=nil;touchPan=nil;stopSweep();quickMode=false;refreshTouchControls()
	if open and not canOpen() then warn("[Inventory] Open blocked: character unavailable, seated or ragdolled"); return end
	clearDrag()
	clearMenus()
	if not open and previewCamera then
		if previewCamera.Camera==workspace.CurrentCamera then
			local camera=previewCamera.Camera
			camera.CFrame=previewCamera.CFrame
			camera.Focus=previewCamera.Focus
			camera.FieldOfView=previewCamera.FOV
		end
		previewCamera=nil
	elseif open and not gui.Enabled and workspace.CurrentCamera then
		local camera=workspace.CurrentCamera
		previewCamera={Camera=camera,CFrame=camera.CFrame,Focus=camera.Focus,FOV=camera.FieldOfView}
	end
	gui.Enabled=open
	Input.ResetSprint()
	layout()
	if open then
		if initial then
			data=initial;render()
			task.defer(function() if gui.Enabled and data==initial then scroll.CanvasPosition=Vector2.new(0,data.Inspected and data.Inspected.Kind=="Arsenal" and supplyY or math.max(0,scroll.AbsoluteCanvasSize.Y-scroll.AbsoluteWindowSize.Y)) end end)
		else request("Get") end
	elseif data and data.Inspected and not busy then request("CloseInspect",{}) end
end
local inspectEvent=RS:WaitForChild("SMInspectBag",10)
if inspectEvent then inspectEvent.OnClientEvent:Connect(function(result)
		if busy then return end
		setOpen(true,result)
	end) end
-- Refresh shared ground storage only when idle; never interrupt an active drag.
task.spawn(function()
	while true do
		task.wait(.7)
		if gui.Enabled and data and data.Inspected and data.Inspected.Ground and not drag and not touchPan and not busy and not sweep and not context and not dialog then
			busy=true
			local ok,result=pcall(function() return remote:InvokeServer("Get") end)
			busy=false
			if ok and result and gui.Enabled and data and not busy and not drag and not sweep and result.Revision>=data.Revision
				and (result.Revision>data.Revision or not result.Inspected) then data=result;render() end
		end
	end
end)
close.Activated:Connect(function() setOpen(false) end)
toggle.Activated:Connect(function() setOpen(not gui.Enabled) end)
CAS:BindActionAtPriority("SMInventoryToggle",function(_,state)
	if UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
	if state==Enum.UserInputState.Begin then setOpen(not gui.Enabled) end
	return Enum.ContextActionResult.Sink
end,false,Enum.ContextActionPriority.High.Value+2,Bind.Inventory)
UIS.InputBegan:Connect(function(input,processed)
	if gui.Enabled and input.UserInputType==Enum.UserInputType.Touch and not drag and not touchPan and not dialog and not context and canScroll() and inside(scroll,point(input)) then
		local p=point(input)
		local overItem=false
		for _,tile in pairs(tiles) do if tile.Visible and inside(tile,p) then overItem=true;break end end
		if not overItem then
			touchPan={Input=input,Start=p,Canvas=scroll.CanvasPosition}
			scroll.ScrollingEnabled=false
		end
	end
	if gui.Enabled and input.UserInputType==Enum.UserInputType.MouseButton1 and shiftHeld() and not dialog and inside(scroll,point(input)) then
		startSweep(point(input))
		return
	end
	if context and (input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch) then
		local p=point(input);local a=context.AbsolutePosition;local b=a+context.AbsoluteSize
		if p.X<a.X or p.Y<a.Y or p.X>b.X or p.Y>b.Y then clearMenus() end
	end
	if gui.Enabled and not UIS:GetFocusedTextBox() and input.KeyCode==Bind.Rotate then rotateItem() end
end)
RunService:BindToRenderStep("SaintMercerInventory",Enum.RenderPriority.Camera.Value+2,function()
	if not gui.Enabled then return end
	if not canOpen() or not previewCamera or workspace.CurrentCamera~=previewCamera.Camera then setOpen(false);return end
	local camera=workspace.CurrentCamera
	local character=player.Character
	local root=character and character:FindFirstChild("HumanoidRootPart")
	if not root then setOpen(false);return end
	local viewport=camera.ViewportSize
	local center=root.Position+Vector3.new(0,.2,0)
	local width=gui:GetAttribute("PreviewWidth") or viewport.X*.5
	local height=gui:GetAttribute("PreviewHeight") or viewport.Y
	-- Slight optical centering correction relative to the wardrobe columns.
	local horizontalBias=width*.02
	local target=shade.AbsolutePosition+Vector2.new((gui:GetAttribute("PreviewX") or 0)+width/2+horizontalBias,(gui:GetAttribute("PreviewY") or 0)+height/2)
	local fullSize=shade.AbsoluteSize
	local portrait=gui:GetAttribute("PreviewPortrait")
	-- Match the desktop character-to-screen height ratio on every landscape device.
	local distance=10
	-- Match the accepted desktop/phone zoom, but fit narrower preview regions.
	-- The wardrobe columns consume about 18% of preview width on each side.
	local slotSize=math.max(12,math.min(62,width*.18,height*.20))
	local clearWidth=math.max(1,width-2*slotSize-16)
	local characterSize=character:GetExtentsSize()
	local halfFov=math.tan(math.rad(45/2))
	local horizontalFit=characterSize.X*fullSize.Y/(2*halfFov*clearWidth)
	local verticalFit=characterSize.Y*fullSize.Y/(2*halfFov*math.max(1,height*.90))
	local depth=characterSize.Z*.5
	local aspect=fullSize.X/math.max(fullSize.Y,1)
	-- Keep the accepted wide-phone framing; constrain narrower tablet layouts.
	if portrait or aspect<1.85 then
		distance=math.max(distance,horizontalFit+depth,verticalFit+depth)
	end
	local front=CFrame.lookAt(center+root.CFrame.LookVector*distance,center)
	camera.CameraType=Enum.CameraType.Scriptable
	camera.FieldOfViewMode=Enum.FieldOfViewMode.Vertical
	camera.FieldOfView=45
	camera.CFrame=front
	-- WorldToScreenPoint and GuiObject.AbsolutePosition use CoreUISafeInsets.
	-- Solve orientation from the actual engine projection, not ViewportSize.
	for _=1,3 do
		local projected=camera:WorldToScreenPoint(center)
		local error=Vector2.new(projected.X,projected.Y)-target
		if error.Magnitude<.25 then break end
		local desired=camera:ScreenPointToRay(target.X,target.Y).Direction.Unit
		local actual=(center-camera.CFrame.Position).Unit
		local axis=desired:Cross(actual)
		if axis.Magnitude<1e-7 then break end
		local angle=math.atan2(axis.Magnitude,math.clamp(desired:Dot(actual),-1,1))
		local cf=camera.CFrame
		camera.CFrame=CFrame.new(cf.Position)*CFrame.fromAxisAngle(axis.Unit,angle)*cf.Rotation
	end
	camera.Focus=CFrame.new(center)
end)
Input.Changed:Connect(function() layout();if gui.Enabled and data and not drag and not busy then render() end end)
safeFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
safeFrame:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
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
