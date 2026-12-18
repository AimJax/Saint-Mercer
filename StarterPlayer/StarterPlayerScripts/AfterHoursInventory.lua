-- Desktop inventory presentation. All mutations use the shared server revision protocol.
local rs=game.ReplicatedStorage
local input=game.UserInputService
local run=game.RunService
local player=game.Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local T=require(script.Parent.UITheme)
local B=require(rs.MercerBindings)
local View=require(script.Parent.AfterHoursView)
local Input=require(script.Parent.InputController)
local State=require(script.Parent.CharacterState)
local defs=require(rs.ItemDefinitions)
local remote=rs:WaitForChild("SMInventory")
local off=UDim2.fromOffset
local white=Color3.new(1,1,1)
local function make(kind,parent,props)
	local o=Instance.new(kind)
	for k,v in props do o[k]=v end
	o.Parent=parent
	return o
end
local function frame(p,x,y,w,h,color,alpha,r)
	local f=make("Frame",p,{Position=off(x,y),Size=off(w,h),BackgroundColor3=color or white,BackgroundTransparency=alpha or (color and 0 or 1),BorderSizePixel=0})
	if r then T.round(f,r) end
	return f
end
local function label(p,txt,x,y,w,h,size,color,font,align)
	return make("TextLabel",p,{Text=txt,Position=off(x,y),Size=off(w,h),TextSize=size or T.Type.body,TextColor3=color or T.Text,
		Font=font or T.Font,TextXAlignment=align or Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,BackgroundTransparency=1})
end
local center,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local function btn(p,txt,x,y,w,h,fn,color)
	local b=make("TextButton",p,{Text=txt,TextSize=14,TextColor3=T.Text,Font=T.Bold,Position=off(x,y),Size=off(w,h),
		BackgroundColor3=color or T.Button,AutoButtonColor=false,BorderSizePixel=0,TextTruncate=Enum.TextTruncate.AtEnd})
	T.round(b) T.hover(b)
	if fn then b.Activated:Connect(fn) end
	return b
end
local function stroke(p,c,width)
	return make("UIStroke",p,{Color=c,Thickness=width or 2,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function accent(p,x,y,w,h)
	local bar=frame(p,x,y,w,h,white,0,h/2)
	T.gradient(bar)
	return bar
end
local function dims(item,rotated)
	local d=defs[item.DefinitionId]
	if rotated==nil then rotated=item.Rotated end
	if rotated then return d.Height,d.Width end
	return d.Width,d.Height
end
local slotNames={Headwear="Headwear",Facewear="Face",Top="Top",Outerwear="Outerwear",Bottom="Bottoms",Hands="Gloves",Footwear="Footwear",Backpack="Backpack",Armor="Armor carrier",Holster="Sidearm",Sling="Primary"}
local order={"Headwear","Facewear","Top","Outerwear","Bottom","Hands","Footwear","Backpack"}
local short={pistol_holster="Holster",weapon_sling="Sling",flashlight="Light",water_bottle="Water",armor_carrier="Carrier"}
local errors={["No space"]="Item does not fit here",["Slow down"]="One moment. Try again.",["Invalid or stale request"]="Storage changed. Select the item again.",["Invalid hotbar assignment"]="Use a carried quick-access item",["Unavailable"]="You can't do that right now",["Bag unavailable"]="Move closer to the container"}
local function mount()
	local gui=make("ScreenGui",nil,{Name="SMInventoryUI",ResetOnSpawn=false,ScreenInsets=Enum.ScreenInsets.None,DisplayOrder=15,Enabled=false})
	gui:SetAttribute("AfterHours",true)
	local trigger=make("BindableEvent",gui,{Name="OpenDesktop"})
	gui.Parent=pg
	task.spawn(function()
		for _=1,15 do
			if pcall(function()
				game.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false)
				game.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false)
			end) then break end
			task.wait(.2)
		end
	end)
	local shade=make("Frame",gui,{Name="World",Size=UDim2.fromScale(1,1),BackgroundColor3=T.Midnight,BackgroundTransparency=.12,Active=true,BorderSizePixel=0})
	make("UIGradient",shade,{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.44),NumberSequenceKeypoint.new(.49,.94),NumberSequenceKeypoint.new(1,.44)})})
	local canvas=frame(shade,0,0,1440,810)
	canvas.Name="Desktop" canvas.AnchorPoint=Vector2.new(.5,.5) canvas.Position=UDim2.fromScale(.5,.5)
	local scale=make("UIScale",canvas,{Scale=1})
	local function resize()
		local v=shade.AbsoluteSize
		scale.Scale=math.clamp(math.min(v.X/1440,v.Y/810),.35,2.5)
	end
	shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize) resize()
	local blur=make("BlurEffect",game.Lighting,{Name="SMAfterHours",Enabled=false,Size=0})
	local data,selected,busy,drag,turn,chosenSlot,activeGrid
	local sections,tiles,slots,quick={},{},{},{}
	local render,actions,request,setOpen,selectItem,begin,rotate,clearDrag
	local serial=0
	local opened=false
	local diagnostics
	local offset=48
	local left=frame(canvas,offset,125,488,626,T.Panel,.055,20)
	left.Name="Belongings"
	local gear=frame(canvas,972,125,420,626,T.Panel,.055,20)
	gear.Name="Equipment"
	local avatarArea=frame(canvas,536,76,436,497)
	avatarArea.Name="RotateCharacter"
	local avatar=View.avatar(avatarArea,player)
	local actionBox=frame(canvas,551,590,406,161,T.Panel,.04,17)
	actionBox.Name="Actions"
	local rustle=make("Sound",gui,{Name="InventoryRustle",SoundId="rbxassetid://9113837381",Volume=.38})
	local close=btn(canvas,"Close     "..B.label(B.Inventory),1252,68,140,39,function() setOpen(false) end,T.Midnight)
	close.BackgroundTransparency=.16
	label(left,"Belongings",20,14,245,34,25,T.Text,T.Bold)
	local weight=label(left,"",256,17,210,28,15,T.Muted,T.Font,right)
	local scroll=make("ScrollingFrame",left,{Name="Storage",Position=off(18,56),Size=off(463,452),CanvasSize=off(0,0),BorderSizePixel=0,
		ScrollBarThickness=4,ScrollBarImageColor3=T.Pink,BackgroundTransparency=1,ScrollingDirection=Enum.ScrollingDirection.Y,ClipsDescendants=true})
	local quickPanel=frame(left,20,517,448,100)
	label(gear,"Equipment",20,14,250,34,25,T.Text,T.Bold)
	label(gear,"WORN",300,18,100,26,12,T.Muted,T.Bold,right)
	local equip=frame(gear,20,61,380,552)
	local spin=btn(canvas,"‹      Drag to turn      ›",665,543,178,32,nil,T.Midnight)
	spin.BackgroundTransparency=.36 spin.TextSize=13
	local feedback=label(canvas,"",48,760,1344,33,15,T.Text,T.Bold,center)
	feedback.TextStrokeTransparency=.42
	local function notify(txt,bad,quiet)
		feedback.Text=txt or ""
		feedback.TextColor3=bad and T.Danger or T.Text
		feedback.TextTransparency=1
		T.animate(feedback,{TextTransparency=0})
		if bad and not quiet then T.cue("error") end
	end
	local function hint()
		notify("Click gear to equip / unequip     •     Drag to move     •     "..B.label(B.Rotate).."  Rotate     •     Shift + click  Quick transfer     •     Right-click  Actions")
	end
	local function inside(o,p)
		local a=o.AbsolutePosition local b=a+o.AbsoluteSize
		return o.Visible and p.X>=a.X and p.X<b.X and p.Y>=a.Y and p.Y<b.Y
	end
	local function pointer() return input:GetMouseLocation()-game.GuiService:GetGuiInset() end
	local function find(id)
		if not id or not data then return end
		for _,key in {"Personal","Backpack","Inspected","Armor","Holster","Sling"} do
			local section=key=="Personal" and data or data[key]
			if section then for _,i in section.Items do if i.Id==id then return i,section end end end
		end
		for slot,item in data.Equipped do if item.Id==id then return item,nil,slot end end
	end
	local function canOpen()
		local c=player.Character local h=c and c:FindFirstChildOfClass("Humanoid")
		return h and State.Resolve(h,false,os.clock())=="Grounded" and not Input.ReviewOpen() and not Input.IsWardrobeOpen()
	end
	local function fits(section,item,x,y,rot)
		local w,h=dims(item,rot)
		local d=defs[item.DefinitionId]
		if x<1 or y<1 or x+w-1>section.Width or y+h-1>section.Height then return false end
		if section~=data and d.ContainerType then return false end
		if section.Kind=="PistolHolster" and d.HoldType~="Pistol" or section.Kind=="RifleSling" and d.HoldType~="Rifle" then return false end
		if section.Kind=="PlateCarrier" and (not d.PlateType or rot or x%2==0) then return false end
		for _,other in section.Items do
			if other.Id~=item.Id then
				local a,b=dims(other)
				if x<other.X+a and other.X<x+w and y<other.Y+b and other.Y<y+h then return false end
			end
		end
		return true
	end
	local function move(item,to)
		for _,rot in {false,true} do
			for y=1,to.Height do for x=1,to.Width do
				if fits(to,item,x,y,rot) then request("Move",{Id=item.Id,Container=to.Id,X=x,Y=y,Rotated=rot}) return end
			end end
		end
		notify("No room for this item in the destination",true)
	end
	local function content(slot)
		local s=data[slot]
		if s and slot~="Backpack" then return s.Items[1] end
	end
	local function selectSlot(slot)
		local obj=content(slot) or data.Equipped[slot]
		if obj then selectItem(obj.Id,slot) return end
		for _,i in data.Items do
			local d=defs[i.DefinitionId]
			if (d.EquipmentSlot or d.ClothingSlot)==slot then selectItem(i.Id) return end
		end
		notify("Find compatible equipment for "..slotNames[slot]:lower())
	end
	-- Resolve nested plate and weapon controls before their parent slots.
	local details={}
	local function itemAt(p)
		if inside(scroll,p) then
			for id,tile in tiles do if inside(tile,p) then return id end end
		elseif inside(gear,p) then
			for button,id in details do if inside(button,p) then return id end end
			for slot,b in slots do
				if inside(b,p) then
					local item=data.Equipped[slot]
					if slot=="Holster" or slot=="Sling" then item=content(slot) or item end
					return item and item.Id,slot
				end
			end
		elseif inside(quickPanel,p) then
			for i,b in quick do if inside(b,p) then return data.Hotbar[tostring(i)],nil,i end end
		end
	end
	local tip=frame(canvas,0,0,294,100,T.Midnight,.025,11)
	tip.Name="ItemTooltip" tip.Visible=false tip.ZIndex=30
	stroke(tip,T.Line,1)
	local title=label(tip,"",13,8,268,24,16,T.Text,T.Bold)
	local body=label(tip,"",13,35,268,20,14,T.Muted)
	local keys=label(tip,"",13,0,268,20,13,T.Pink,T.Bold)
	body.TextWrapped=true
	for _,o in {title,body,keys} do o.ZIndex=31 end
	local hoverId,hoverQuick,since,lastPoint,lastScroll,lastOrigin
	local function dismiss()
		tip.Visible=false hoverId=nil lastPoint=nil
	end
	local function describe(item,source,slot)
		local d=defs[item.DefinitionId]
		local wearable=d.EquipmentSlot or d.ClothingSlot
		local w,h=dims(item)
		local lines={d.Category..(slot and "  /  Equipped" or wearable and "  /  Unequipped" or source==data.Armor and "  /  Installed" or "")}
		if d.Description and d.Description~="" then table.insert(lines,d.Description) end
		table.insert(lines,string.format("%d x %d   /   %.2f kg",w,h,d.Weight*item.Quantity)..(d.MaxStack>1 and "   /   Qty "..item.Quantity or ""))
		if item.Condition and (d.PlateType or item.Condition<d.MaxCondition) then
			table.insert(lines,"Condition "..math.round(item.Condition).." / "..d.MaxCondition)
		end
		if d.ProtectionRating then table.insert(lines,"Protection "..d.ProtectionRating) end
		local storage=slot and data[slot]
		if storage and storage.Items then table.insert(lines,string.format("%d x %d storage   /   %d items",storage.Width,storage.Height,#storage.Items)) end
		title.Text=d.Name body.Text=table.concat(lines,"\n")
		local height=game.TextService:GetTextSize(body.Text,14,T.Font,Vector2.new(268,400)).Y+6
		body.Size=off(268,height)
		keys.Text=hoverQuick and "Click select   /   Right-click clear" or "Click "..(slot and "unequip" or source==data and wearable and "equip" or "select").."   /   Right-click actions"
		keys.Position=off(13,39+height)
		tip.Size=off(294,68+height)
	end
	local function hover()
		local p=pointer()
		local origin=canvas.AbsolutePosition
		local moved=p~=lastPoint or scroll.CanvasPosition~=lastScroll or origin~=lastOrigin
		if moved then
			lastPoint,lastScroll,lastOrigin=p,scroll.CanvasPosition,origin
			local id,_,hot=itemAt(p)
			if id~=hoverId or hot~=hoverQuick then
				hoverId,hoverQuick,since=id,hot,os.clock()
				tip.Visible=false
			end
		end
		if not hoverId or (tip.Visible and not moved) then return end
		if not tip.Visible then
			if os.clock()-since<.25 then return end
			local item,source,slot=find(hoverId)
			if not item then dismiss() return end
			describe(item,source,slot)
			tip.Visible=true
		end
		local q=(p-origin)/scale.Scale
		local h=tip.Size.Y.Offset
		tip.Position=off(math.clamp(q.X>1120 and q.X-312 or q.X+18,6,1140),math.clamp(q.Y+16,6,804-h))
	end
	local focusId
	local function split(item)
		actionBox:ClearAllChildren() T.round(actionBox,17)
		local amount=math.max(1,math.floor(item.Quantity/2))
		label(actionBox,"Split "..defs[item.DefinitionId].Name,18,10,368,32,19,T.Text,T.Bold)
		local n=label(actionBox,tostring(amount),99,50,206,34,19,T.Text,T.Bold,center)
		for _,delta in {-1,1} do
			btn(actionBox,delta<0 and "−" or "+",delta<0 and 20 or 327,50,59,34,function()
				amount=math.clamp(amount+delta,1,item.Quantity-1) n.Text=tostring(amount)
			end)
		end
		btn(actionBox,"Cancel",20,103,176,37,actions)
		btn(actionBox,"Split stack",206,103,180,37,function() request("Split",{Id=item.Id,Quantity=amount}) end,T.Active)
	end
	actions=function()
		actionBox:ClearAllChildren() T.round(actionBox,17)
		local item,source,slot=find(selected)
		if not item then
			label(actionBox,"Your inventory",20,13,365,29,22,T.Text,T.Bold)
			label(actionBox,"Hover for info. Right-click for actions.",20,49,370,24,15,T.Muted)
			label(actionBox,"Click gear to equip or unequip.",20,75,370,24,15,T.Muted)
			accent(actionBox,20,119,98,4)
			return
		end
		local d=defs[item.DefinitionId]
		local w,h=dims(item)
		local where=slot and "Equipped" or source==data and "Personal" or source==data.Backpack and "Backpack" or source==data.Armor and "Installed" or source==data.Inspected and "Container" or data.HeldItem==item.Id and "Drawn" or "Stowed"
		label(actionBox,d.Name,17,10,283,29,21,T.Text,T.Bold)
		label(actionBox,where,285,13,104,24,14,T.Pink,T.Bold,right)
		label(actionBox,string.format("%d × %d   /   %.2f kg   /   %s",w,h,d.Weight*item.Quantity,d.PlateType and math.round(item.Condition).."% condition" or d.Name=="Backpack" and "Personal storage" or item.Quantity>1 and item.Quantity.." units" or d.Category),18,39,374,23,14,T.Muted)
		local list={}
		local function add(name,fn) table.insert(list,{name,fn}) end
		local function send(name,act,extra)
			add(name,function()
				local f=extra or {} f.Id=item.Id request(act,f)
			end)
		end
		local target=d.EquipmentSlot or d.ClothingSlot
		local dedicated=source and (source==data.Holster or source==data.Sling)
		local carried=source and (source==data or source==data.Backpack)
		if slot then
			if slot=="Backpack" then add("View contents",function() scroll.CanvasPosition=Vector2.new(0,activeGrid or 0) end) end
			local child=slot~="Backpack" and content(slot)
			if child then add("Contents",function() selectItem(child.Id) end) end
			if slot=="Armor" then
				for _,s in {data,data.Backpack} do
					if s then for _,i in s.Items do
						if defs[i.DefinitionId].PlateType and (not child or child.Condition<i.Condition) then
							add(child and "Replace plate" or "Install plate",function() request(child and "ReplacePlate" or "InstallPlate",{Id=i.Id}) end)
							break
						end
					end end
					if #list>(child and 1 or 0) then break end
				end
			end
			send("Unequip","Unequip",{Slot=slot})
		else
			if target and source==data then send(data.Equipped[target] and "Swap gear" or "Equip","Equip",{Slot=target}) end
			if d.ContainerType and source==data then
				if data.Inspected and data.Inspected.BagId==item.Id then send("Close","CloseInspect") else send("Open","Inspect") end
			end
			if source==data.Armor then
				send("Remove plate","RemovePlate")
				add("Carrier",function() selectItem(data.Equipped.Armor.Id) end)
			elseif dedicated then
				local hol=source==data.Holster
				if data.HeldItem==item.Id then send("Holster","Holster") else send("Draw","Draw") end
				send("Remove",hol and "RemoveFromHolster" or "RemoveFromSling")
				add(hol and "Holster gear" or "Sling gear",function() selectItem(data.Equipped[hol and "Holster" or "Sling"].Id) end)
			elseif carried then
				if d.HoldType=="Pistol" then
					local opened=data.Inspected and data.Inspected.Kind=="PistolHolster" and data.Inspected
					local dest=opened or data.Holster
					if dest then send(dest.Items[1] and "Swap sidearm" or "Store sidearm","StoreInHolster",{Container=opened and opened.Id or nil})
					else add("Find holster",function() selectSlot("Holster") end) end
				elseif d.HoldType=="Rifle" then
					if data.Sling and not data.Sling.Items[1] then send("Store primary","StoreInSling")
					elseif not data.Sling then add("Find sling",function() selectSlot("Sling") end) end
				elseif d.PlateType then
					local old=content("Armor")
					if not data.Armor then add("Find carrier",function() selectSlot("Armor") end)
					elseif not old then send("Install plate","InstallPlate")
					elseif item.Condition>old.Condition then send("Replace plate","ReplacePlate") end
				end
				if d.HoldType then
					if data.HeldItem==item.Id then send("Put away","Holster") else send("Hold","Draw") end
				end
			end
			if source~=data and not dedicated and source~=data.Armor then add("To personal",function() move(item,data) end) end
			if not d.ContainerType and data.Backpack and source~=data.Backpack then add("To backpack",function() move(item,data.Backpack) end) end
			if not d.ContainerType and data.Inspected and source~=data.Inspected and data.Inspected.Kind=="StandardBackpack" then add("To open bag",function() move(item,data.Inspected) end) end
			if d.MaxStack>1 and item.Quantity>1 then add("Split stack",function() split(item) end) end
			if w~=h and not dedicated then add("Rotate  "..B.label(B.Rotate),rotate) end
			if #list>=6 then
				for j,a in list do if a[1]=="Hold" then table.remove(list,j) break end end
			end
			send("Drop","Drop")
		end
		local cols=#list<=2 and 2 or 3
		local width=math.floor((380-cols*6)/cols)
		for idx,a in list do
			local b=btn(actionBox,a[1],16+((idx-1)%cols)*(width+6),68+math.floor((idx-1)/cols)*42,width,36,a[2],idx==1 and T.Active or T.Button)
			if idx==1 then accent(b,8,31,width-16,2) end
			if a[1]=="Drop" then b.TextColor3=T.Danger end
		end
	end
	selectItem=function(id,slot,silent)
		dismiss()
		selected=id chosenSlot=slot
		for key,b in tiles do
			local line=b:FindFirstChildOfClass("UIStroke")
			if line then line.Enabled=key==selected end
		end
		for key,b in slots do
			local line=b:FindFirstChildOfClass("UIStroke")
			if line then line.Enabled=key==slot or data.Equipped[key] and data.Equipped[key].Id==selected or content(key) and content(key).Id==selected or false end
		end
		actions()
		if not silent then
			local item=find(id)
			local def=item and defs[item.DefinitionId]
			if not (def and (def.EquipmentSlot or def.ClothingSlot)) then T.cue() end
		end
		actionBox.BackgroundTransparency=.22
		T.animate(actionBox,{BackgroundTransparency=.04},T.Time.select)
	end
	local supplyY
	local function grid(section,name,y)
		local used=0
		for _,item in section.Items do local w,h=dims(item) used+=w*h end
		local total=section.Width*section.Height
		label(scroll,name,2,y,255,24,15,T.Text,T.Bold)
		label(scroll,string.format("%d / %d    ·    %d free",used,total,total-used),230,y,section==data.Inspected and 175 or 220,24,14,T.Muted,T.Font,right)
		if section==data.Inspected then
			btn(scroll,"×",414,y,36,24,function() request("CloseInspect",{}) end)
		end
		frame(scroll,2,y+29,448,3,T.Cell)
		if used>0 then accent(scroll,2,y+29,448*used/total,3) end
		local cell=math.min(56,math.floor(448/section.Width))
		local box=frame(scroll,2,y+41,cell*section.Width,cell*section.Height)
		box.Name=name
		table.insert(sections,{box=box,s=section,cell=cell})
		for row=1,section.Height do for col=1,section.Width do
			frame(box,(col-1)*cell+2,(row-1)*cell+2,cell-4,cell-4,T.Cell,.36,7)
		end end
		for _,item in section.Items do
			local def=defs[item.DefinitionId]
			local a,b=dims(item)
			local w,h=a*cell-4,b*cell-4
			local id=item.DefinitionId
			local tile=btn(box,"",(item.X-1)*cell+2,(item.Y-1)*cell+2,w,h,nil,T.Tile)
			tile.Name=id
			tiles[item.Id]=tile
			local line=stroke(tile,T.Pink,2)
			line.Enabled=item.Id==selected
			local tiny=w<75
			local nameText=(tiny or w<145) and (short[id] or def.Name) or def.Name
			local has=View.item(tile,id,item.Rotated,w-8,h-24)
			if not has then
				local symbol=def.Category=="Clothing" and def.ClothingSlot or def.Category=="Ammunition" and "Ammo" or def.Category=="Magazine" and "Mag" or nil
				if symbol and def.Category=="Clothing" then
					local icon=frame(tile,w/2-22,h/2-31,44,44)
					T.Icon(icon,symbol)
				elseif symbol then
					for j=-1,1 do frame(tile,w/2+j*7-2,(h-17)/2-8,4,15,T.Muted,0,2) end
				elseif id=="water_bottle" then
					frame(tile,w/2-8,h/2-27,16,34,T.Armor,.15,5) frame(tile,w/2-5,h/2-34,10,7,T.Text,0,2)
				else
					frame(tile,w/2-3,(h-17)/2-10,6,20,T.Coral,0,2) frame(tile,w/2-10,(h-17)/2-3,20,6,T.Coral,0,2)
				end
			end
			label(tile,nameText,1,h-20,w-2,19,tiny and 10 or w<125 and 12 or 14,T.Text,T.Bold,center)
			if item.Quantity>1 or item.Rounds~=nil then
				local qty=label(tile,"×"..item.Quantity,w-26,1,25,14,10,T.Text,T.Bold,right)
				qty.BackgroundTransparency=.05 qty.BackgroundColor3=T.Tile
			end
			if w>110 and h>70 then label(tile,a.."×"..b,8,4,w-12,15,11,T.Muted,T.Bold) end
			for index,hotId in data.Hotbar do
				if hotId==item.Id then
					local badge=label(tile,B.label(B.Quick[tonumber(index)]),3,3,18,18,11,T.Text,T.Bold,center)
					badge.BackgroundColor3=T.Active badge.BackgroundTransparency=0 T.round(badge,5)
				end
			end
			tile.InputBegan:Connect(function(i)
				if i.UserInputType==Enum.UserInputType.MouseButton1 then begin(item,i)
				elseif i.UserInputType==Enum.UserInputType.MouseButton2 then selectItem(item.Id) end
			end)
		end
		return y+41+cell*section.Height+16
	end
	local function equipment()
		equip:ClearAllChildren() table.clear(slots) table.clear(details)
		for j,slot in order do
			local item=data.Equipped[slot]
			local b=btn(equip,"",(j-1)%2*194,math.floor((j-1)/2)*61,186,54,nil,item and T.Button or T.Cell)
			b.Name=slot slots[slot]=b
			local mark=frame(b,7,9,34,34)
			T.Icon(mark,slot=="Backpack" and "Inventory" or slot)
			label(b,slotNames[slot],47,6,134,20,14,T.Text,T.Bold)
			label(b,item and defs[item.DefinitionId].Name or "Empty",47,27,133,19,12,item and T.Stamina or T.Muted)
			stroke(b,T.Pink).Enabled=item~=nil and item.Id==selected
		end
		label(equip,"PROTECTION",0,252,370,23,13,T.Muted,T.Bold)
		local carrier=data.Equipped.Armor
		local plate=content("Armor")
		local b=btn(equip,"",0,281,380,85,nil,T.Button)
		slots.Armor=b b.Name="Armor"
		stroke(b,T.Pink).Enabled=carrier~=nil and (selected==carrier.Id or plate~=nil and plate.Id==selected)
		label(b,carrier and defs[carrier.DefinitionId].Name or "Armor carrier",14,8,265,23,16,T.Text,T.Bold)
		local capacity=data.Armor and math.floor(data.Armor.Width/2) or 0
		label(b,carrier and (#data.Armor.Items.." / "..capacity) or "Empty",281,9,84,21,14,T.Muted,T.Bold,right)
		local pct=plate and math.round(plate.Condition) or 0
		label(b,plate and "Plate condition  "..pct.."%" or carrier and "Empty plate slot" or "Equip a carrier to install a plate",14,34,239,21,13,T.Muted)
		if plate then details[btn(b,"Inspect plate",250,31,115,27,nil,T.Active)]=plate.Id end
		frame(b,14,65,352,6,T.Midnight,0,3)
		if pct>0 then frame(b,14,65,352*pct/100,6,T.Armor,0,3) end
		label(equip,"WEAPONS",0,375,330,23,13,T.Muted,T.Bold)
		for j,slot in {"Sling","Holster"} do
			local obj=data.Equipped[slot]
			local child=content(slot)
			local key=B.label(j==1 and B.Primary or B.Sidearm)
			local drawn=child and child.Id==data.HeldItem
			local row=btn(equip,"",0,406+(j-1)*72,380,64,nil,drawn and T.Active or T.Button)
			row.Name=slot slots[slot]=row
			stroke(row,T.Pink).Enabled=obj~=nil and (selected==obj.Id or child~=nil and child.Id==selected)
			local tag=label(row,key,12,14,34,36,17,T.Text,T.Bold,center)
			tag.BackgroundColor3=T.Midnight tag.BackgroundTransparency=.14 T.round(tag,7)
			label(row,slotNames[slot]..(child and (drawn and "   /   Drawn" or "   /   Stowed") or ""),60,7,240,23,15,T.Text,T.Bold)
			local name=child and defs[child.DefinitionId].Name or obj and "Empty slot" or j==1 and "Equip a weapon sling" or "Equip a pistol holster"
			label(row,name,60,32,244,21,13,T.Muted)
			if child then details[btn(row,"Gear",300,16,68,31,nil,T.Midnight)]=obj.Id end
		end
	end
	-- Retain one hidden grid. Never enable it until a fresh server snapshot matches.
	local cached
	local function fingerprint(s)
		local fields={s.Id,s.Revision,s.HeldItem or "-",s.ReadyItem or "-"}
		for _,section in {s,s.Backpack,s.Inspected,s.Holster,s.Sling,s.Armor} do
			if section then
				table.insert(fields,section.Id)
				for _,item in section.Items do
					table.insert(fields,item.Id)
					table.insert(fields,item.Condition or 0)
				end
			end
		end
		return table.concat(fields,"/")
	end
	render=function()
		if not gui.Enabled or not data then return end
		dismiss()
		local start=os.clock()
		local key=fingerprint(data)
		scroll.Visible=true quickPanel.Visible=true equip.Visible=true
		if cached==key then
			-- Drag destinations compare section references with the latest snapshot.
			for _,info in sections do
				for _,s in {data,data.Backpack,data.Inspected} do
					if s and s.Id==info.s.Id then info.s=s break end
				end
			end
			selectItem(selected,chosenSlot,true)
			if run:IsStudio() then gui:SetAttribute("RenderMs",(os.clock()-start)*1000) end
			return
		end
		View.release()
		table.clear(tiles) table.clear(sections) table.clear(quick)
		scroll:ClearAllChildren() quickPanel:ClearAllChildren()
		if not find(selected) then selected=nil end
		weight.Text=string.format("%.2f kg carried",data.CarriedWeight or data.Weight)
		local y=grid(data,"Personal",0)
		activeGrid=y
		if data.Backpack then y=grid(data.Backpack,"Backpack",y)
		else label(scroll,"Backpack   /   Equip a bag for more room",2,y,440,29,14,T.Muted) y+=44 end
		if data.Inspected then
			local source=data.Inspected
			supplyY=y
			y=grid(source,(source.Ground and "Nearby  /  " or "Open  /  ")..(source.Kind=="Arsenal" and "Arsenal Supply Crate" or source.Kind=="PistolHolster" and "Holster" or source.Kind=="RifleSling" and "Sling" or source.Kind=="PlateCarrier" and "Carrier" or "Backpack"),y)
		end
		scroll.CanvasSize=off(0,y)
		label(quickPanel,"QUICK ACCESS",0,0,180,24,13,T.Muted,T.Bold)
		label(quickPanel,"Drag here to assign",188,0,260,24,13,T.Muted,T.Font,right)
		for i=1,5 do
			local id=data.Hotbar[tostring(i)]
			local item=find(id)
			local b=btn(quickPanel,"",(i-1)*91,30,84,58,nil,item and T.Tile or T.Cell)
			b.Name="Quick"..i quick[i]=b
			label(b,B.label(B.Quick[i]),6,4,30,20,14,T.Text,T.Bold)
			label(b,item and (short[item.DefinitionId] or defs[item.DefinitionId].Name) or "+",1,24,82,27,13,T.Muted,T.Bold,center)
			b.InputBegan:Connect(function(ev)
				if ev.UserInputType==Enum.UserInputType.MouseButton2 and item then request("ClearHotbar",{Slot=i})
				elseif ev.UserInputType==Enum.UserInputType.MouseButton1 then
					if item then begin(item,ev,i)
					else
						local chosen=find(selected)
						if chosen and defs[chosen.DefinitionId].HoldType then request("AssignHotbar",{Id=chosen.Id,Slot=i})
						else notify("Select a carried item, then choose this shortcut") end
					end
				end
			end)
		end
		equipment() actions()
		cached=key
		if run:IsStudio() then gui:SetAttribute("RenderMs",(os.clock()-start)*1000) end
	end
	local lastRequest=-1
	local function toEnd()
		task.defer(function()
			scroll.CanvasPosition=Vector2.new(0,data and data.Inspected and data.Inspected.Kind=="Arsenal" and supplyY*scale.Scale or math.max(0,scroll.AbsoluteCanvasSize.Y-scroll.AbsoluteWindowSize.Y))
		end)
	end
	request=function(act,fields)
		if busy or not gui.Enabled or not data and act~="Get" then return end
		busy=true
		local epoch=serial
		local delay=.14-(os.clock()-lastRequest)
		if delay>0 then task.wait(delay) end
		if epoch~=serial then busy=false return end
		lastRequest=os.clock()
		if fields then fields.Revision=data.Revision end
		local ok,result=pcall(remote.InvokeServer,remote,act,fields)
		busy=false
		local wearable=T.equipmentReceipt(act,fields,ok and result)
		if epoch~=serial or not gui.Enabled then return end
		if not ok or not result then notify("Connection lost. Try again.",true,wearable) return end
		if act=="Get" and data and result.Revision==data.Revision and data.Inspected and result.Inspected and not result.Error then return end
		data=result
		render()
		if result.Error then notify(errors[result.Error] or result.Error,true,wearable)
		elseif act=="Get" then hint()
		else
			if act=="Inspect" then toEnd() end
			if not wearable then T.cue("done") end
			local messages={Drop="Dropped nearby",Inspect="Container opened",CloseInspect="Container closed",InstallPlate="Plate installed",ReplacePlate="Plate exchanged",AssignHotbar="Shortcut assigned",Equip="Equipped",Unequip="Returned to personal storage",StoreInHolster="Sidearm stored",RemoveFromHolster="Sidearm removed",Holster="Put away",Draw="Now holding item"}
			notify(messages[act] or "Inventory updated")
		end
	end
	local function target(p,d)
		local item=d.item
		if d.worn then
			if inside(scroll,p) then return scroll,"Unequip",{Id=item.Id,Slot=d.worn},"Return to personal storage" end
			return nil,nil,nil,"Drag to belongings to unequip"
		end
		local def=defs[item.DefinitionId]
		for idx,b in quick do if inside(b,p) then
			if d.hot then return b,"SwapHotbar",{Slot=d.hot,Target=idx},"Swap shortcuts" end
			local _,s=find(item.Id)
			if def.HoldType and (s==data or s==data.Backpack) then return b,"AssignHotbar",{Id=item.Id,Slot=idx},"Assign shortcut" end
			return b,nil,nil,"Only carried usable items can be assigned"
		end end
		if d.hot then return nil,"ClearHotbar",{Slot=d.hot},"Remove shortcut" end
		for slot,b in slots do if inside(b,p) then
			if (def.EquipmentSlot or def.ClothingSlot)==slot then return b,"Equip",{Slot=slot,Id=item.Id},"Equip "..def.Name end
			if slot=="Holster" and data.Holster and def.HoldType=="Pistol" then return b,"StoreInHolster",{Id=item.Id},content(slot) and "Swap sidearms" or "Store sidearm" end
			if slot=="Sling" and data.Sling and def.HoldType=="Rifle" and not content(slot) then return b,"StoreInSling",{Id=item.Id},"Store primary" end
			if slot=="Armor" and data.Armor and def.PlateType then
				local old=content(slot)
				if old and old.Condition>=item.Condition then return b,nil,nil,"Use a plate in better condition" end
				return b,old and "ReplacePlate" or "InstallPlate",{Id=item.Id},"Fit plate"
			end
			return b,nil,nil,"Requires compatible "..slotNames[slot]:lower().." equipment"
		end end
		if inside(scroll,p) then
			for _,section in sections do if inside(section.box,p) then
				local to=section.s
				local cell=section.cell
				local q=(p-section.box.AbsolutePosition)/(cell*scale.Scale)
				local w,h=dims(item,d.rot)
				local x,y=math.floor(q.X-w/2+.5)+1,math.floor(q.Y-h/2+.5)+1
				local region={section.box,x,y,w,h,cell}
				for _,other in to.Items do if other.Id~=item.Id and inside(tiles[other.Id],p) then
					local dest=defs[other.DefinitionId]
					if dest.ContainerType and to==data and not def.ContainerType then
						if dest.ContainerType=="StandardBackpack" or dest.ContainerType=="PistolHolster" and def.HoldType=="Pistol" or dest.ContainerType=="RifleSling" and def.HoldType=="Rifle" or dest.ContainerType=="PlateCarrier" and def.PlateType then
							return tiles[other.Id],"StoreInBag",{Id=item.Id,Target=other.Id},"Store in "..dest.Name
						end
					elseif other.DefinitionId==item.DefinitionId and other.Quantity<def.MaxStack then
						return tiles[other.Id],"Merge",{Id=item.Id,Target=other.Id},"Combine stacks"
					end
				end end
				if to.Kind=="PistolHolster" and def.HoldType=="Pistol" then return section.box,"StoreInHolster",{Id=item.Id,Container=to.Id},"Store or exchange" end
				if fits(to,item,x,y,d.rot) then return region,"Move",{Id=item.Id,X=x,Y=y,Rotated=d.rot,Container=to.Id},"Place item" end
				return region,nil,nil,"Item does not fit here"
			end end
		end
		if not inside(left,p) and not inside(gear,p) and not inside(actionBox,p) then return nil,"Drop",{Id=item.Id},"Release to drop nearby" end
		return nil,nil,nil,"Choose an empty space or a matching slot"
	end
	local highlight=frame(canvas,0,0,0,0,T.Stamina,.6,7)
	highlight.ZIndex=16 highlight.Visible=false
	local ghost=label(canvas,"",0,0,0,0,13,T.Text,T.Bold,center)
	ghost.ZIndex=17 ghost.BackgroundTransparency=.28 ghost.BackgroundColor3=T.Active ghost.Visible=false
	ghost.AnchorPoint=Vector2.new(.5,.5) ghost.TextWrapped=true T.round(ghost)
	clearDrag=function()
		drag=nil ghost.Visible=false highlight.Visible=false
	end
	begin=function(item,ev,hot)
		if busy or drag or turn then return end
		dismiss()
		if input:IsKeyDown(Enum.KeyCode.LeftShift) or input:IsKeyDown(B.Sprint) or input:IsKeyDown(Enum.KeyCode.RightShift) then
			request("QuickTransfer",{Id=item.Id}) return
		end
		drag={revision=data.Revision,item=item,rot=item.Rotated or false,start=pointer(),hot=hot}
	end
	local function hoverDrag(dt)
		local p=pointer()
		if not drag.active and (p-drag.start).Magnitude<5 then return end
		drag.active=true
		local w,h=dims(drag.item,drag.rot)
		ghost.Text=defs[drag.item.DefinitionId].Name
		ghost.Size=off(56*w-4,56*h-4)
		local s=scale.Scale
		local origin=canvas.AbsolutePosition
		local q=(p-origin)/s
		ghost.Position=off(q.X,q.Y) ghost.Visible=true
		if inside(scroll,p) then
			local dy=(p.Y-scroll.AbsolutePosition.Y)/s
			local dir=dy<26 and -1 or dy>426 and 1 or 0
			if dir~=0 then scroll.CanvasPosition+=Vector2.new(0,dir*dt*400) end
		end
		local o,act,_,msg=target(p,drag)
		if feedback.Text~=msg then notify(msg) end
		feedback.TextColor3=act and T.Text or T.Danger
		highlight.Visible=o~=nil
		if o then
			highlight.BackgroundColor3=act and T.Stamina or T.Danger
			if type(o)=="table" then
				local box,x,y,a,b,cell=table.unpack(o)
				local pos=(box.AbsolutePosition-origin)/s
				highlight.Position=off(pos.X+(x-1)*cell,pos.Y+(y-1)*cell)
				highlight.Size=off(a*cell,b*cell)
			else
				local pos=(o.AbsolutePosition-origin)/s
				highlight.Position=off(pos.X,pos.Y) highlight.Size=off(o.AbsoluteSize.X/s,o.AbsoluteSize.Y/s)
			end
		end
	end
	rotate=function()
		if drag then drag.rot=not drag.rot drag.active=true return end
		local item,source=find(selected)
		if not source then return end
		local w,h=dims(item)
		if w==h then notify("This item is square") return end
		if fits(source,item,item.X,item.Y,not item.Rotated) then request("Move",{Id=item.Id,X=item.X,Y=item.Y,Rotated=not item.Rotated})
		else notify("No room to rotate here. Drag and press "..B.label(B.Rotate).." to turn.",true) end
	end
	local angleAtPress,radiansPerPixel
	local function updateTurn()
		avatar.rotate(angleAtPress+(input:GetMouseLocation().X-turn)*radiansPerPixel)
	end
	input.InputBegan:Connect(function(i)
		if not gui.Enabled or input:GetFocusedTextBox() then return end
		if i.KeyCode==B.Rotate then rotate() end
		local leftClick=i.UserInputType==Enum.UserInputType.MouseButton1
		if leftClick or i.UserInputType==Enum.UserInputType.MouseButton2 then
			dismiss()
			if data and not busy and not turn and not drag and inside(gear,pointer()) then
				local id,key=itemAt(pointer())
				local item,_,slot=find(id)
				if item and leftClick and not input:IsKeyDown(Enum.KeyCode.LeftShift) and not input:IsKeyDown(Enum.KeyCode.RightShift) then
					drag={item=item,start=pointer(),worn=slot,detail=true,revision=data.Revision}
				elseif item then selectItem(id,slot)
				elseif key then selectSlot(key) end
			end
		end
		if i.UserInputType==Enum.UserInputType.MouseButton1 and (inside(avatarArea,pointer()) or inside(spin,pointer())) then
			turn=input:GetMouseLocation().X
			angleAtPress=avatar.angle()
			radiansPerPixel=.012/scale.Scale
		end
	end)
	input.InputEnded:Connect(function(i)
		if i.UserInputType~=Enum.UserInputType.MouseButton1 then return end
		if turn then updateTurn() turn=nil end
		local d=drag
		if not d then return end
		if not data or d.revision~=data.Revision then clearDrag() return end
		if not d.active and (pointer()-d.start).Magnitude<5 then
			clearDrag()
			if itemAt(pointer())~=d.item.Id then return end
			local item,source,slot=find(d.item.Id)
			if not item then return end
			local def=defs[item.DefinitionId]
			local targetSlot=def.EquipmentSlot or def.ClothingSlot
			if not d.hot and targetSlot and (slot or source==data) then
				request(slot and "Unequip" or "Equip",{Id=item.Id,Slot=targetSlot})
			else selectItem(item.Id) end
			return
		end
		if d.detail and not d.worn then clearDrag() return end
		local _,act,f,msg=target(pointer(),d)
		clearDrag()
		if act then request(act,f) else
			local def=defs[d.item.DefinitionId]
			notify(msg,true,def.EquipmentSlot or def.ClothingSlot)
		end
	end)
	local hidden={}
	local function hidePart(o)
		if o:IsA("BasePart") and hidden[o]==nil then hidden[o]=o.LocalTransparencyModifier o.LocalTransparencyModifier=1 end
	end
	local childConnection
	local function cleanup()
		if diagnostics then if diagnostics.Parent then diagnostics.Enabled=true end diagnostics=nil end
		dismiss() clearDrag() turn=nil selected=nil chosenSlot=nil
		if childConnection then childConnection:Disconnect() childConnection=nil end
		for o,value in hidden do if o.Parent then o.LocalTransparencyModifier=value end end
		table.clear(hidden)
		avatar.close()
		scroll.Visible=false quickPanel.Visible=false equip.Visible=false
		local epoch=serial
		T.animate(blur,{Size=0},T.Time.close)
		task.delay(T.Time.close+.04,function() if epoch==serial and not gui.Enabled then blur.Enabled=false blur.Size=0 end end)
		local inspected=data and data.Inspected
		local revision=data and data.Revision
		data=nil
		if inspected then task.spawn(function()
			task.wait(.15)
			if epoch==serial then pcall(remote.InvokeServer,remote,"CloseInspect",{Revision=revision}) end
		end) end
	end
	setOpen=function(open,initial)
		if open and not canOpen() then return end
		if open==gui.Enabled then
			if open and initial then data=initial render() toEnd() end
			return
		end
		serial+=1
		opened=open gui.Enabled=open
		Input.ResetSprint()
		if not open then cleanup() return end
		local epoch=serial
		local hud=pg:FindFirstChild("ProvingGroundsHUD")
		if hud and hud.Enabled then diagnostics=hud hud.Enabled=false end
		blur.Enabled=true T.animate(blur,{Size=T.Blur},T.Time.open)
		resize()
		canvas.Position=UDim2.new(.5,0,.5,10)
		T.animate(canvas,{Position=UDim2.fromScale(.5,.5)},T.Time.open)
		avatar.open()
		for _,o in player.Character:GetDescendants() do hidePart(o) end
		childConnection=player.Character.DescendantAdded:Connect(hidePart)
		scroll.CanvasPosition=Vector2.zero
		rustle:Stop()
		rustle:Play()
		if initial then
			data=initial render() toEnd()
			if initial.Error then notify(initial.Error,true) else hint() end
		else
			actionBox:ClearAllChildren() T.round(actionBox,17)
			notify("Loading belongings…")
			while busy and serial==epoch do task.wait() end
			if epoch==serial then request("Get") end
		end
	end
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if not gui.Enabled and opened then opened=false serial+=1 cleanup() end
	end)
	gui.Destroying:Connect(function() serial+=1 cleanup() blur:Destroy() end)
	script.Destroying:Connect(function() if gui.Parent then gui:Destroy() end end)
	player.CharacterRemoving:Connect(function() setOpen(false) end)
	input.InputChanged:Connect(function(i)
		if drag and not drag.active and i.UserInputType==Enum.UserInputType.MouseMovement and (pointer()-drag.start).Magnitude>=5 then drag.active=true end
	end)
	input.WindowFocusReleased:Connect(function() dismiss() turn=nil clearDrag() end)
	game.GuiService.MenuOpened:Connect(function() setOpen(false) end)
	trigger.Event:Connect(function() setOpen(true) end)
	game.ContextActionService:BindActionAtPriority("SMInventoryToggle",function(_,state)
		if input:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
		if state==Enum.UserInputState.Begin and (gui.Enabled or Input.CanLook()) then setOpen(not gui.Enabled) end
		return Enum.ContextActionResult.Sink
	end,false,Enum.ContextActionPriority.High.Value+2,B.Inventory)
	rs:WaitForChild("SMInspectBag").OnClientEvent:Connect(function(s) setOpen(true,s) end)
	local elapsed=0
	run.RenderStepped:Connect(function(dt)
		if not gui.Enabled then return end
		if not canOpen() then setOpen(false) return end
		if turn then updateTurn() elseif drag then hoverDrag(dt) elseif data then hover() end
		elapsed+=dt
		if elapsed>.75 and data and data.Inspected and data.Inspected.Ground and not busy and not drag then
			elapsed=0 task.spawn(request,"Get")
		end
	end)
end
return table.freeze({mount=mount})
