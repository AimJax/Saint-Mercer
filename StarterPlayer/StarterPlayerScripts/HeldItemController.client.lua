local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local Theme=require(script.Parent:WaitForChild("UITheme"))
local Input=require(script.Parent:WaitForChild("InputController"))
local Layout=require(script.Parent:WaitForChild("MobileHUDLayout"))
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local inventory=pg:WaitForChild("SMInventoryUI")
local remote=RS:WaitForChild("SMHeldAction",15)
if not remote then warn("[HeldItem] Missing SMHeldAction");return end
local gui=Instance.new("ScreenGui")
gui.Name="SMHeldControls";gui.ResetOnSpawn=false;gui.DisplayOrder=5;gui.Parent=pg
gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets;gui.ClipToDeviceSafeArea=true
local function button(name,size,position)
	local b=Instance.new("TextButton")
	b.Name=name;b.Size=size;b.Position=position;b.AnchorPoint=Vector2.new(.5,1)
	b.BackgroundColor3=Theme.Button;b.BackgroundTransparency=.15;b.BorderSizePixel=0
	b.TextColor3=Theme.Text;b.Font=Enum.Font.GothamMedium;b.TextSize=13
	b.TextWrapped=true;b.AutoButtonColor=false;b.Parent=gui
	local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,4);c.Parent=b
	local stroke=Instance.new("UIStroke");stroke.Color=Theme.Line;stroke.Transparency=.4;stroke.Parent=b
	return b
end
local slots={}
local keys={Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four,Enum.KeyCode.Five}
local use=button("Use",UDim2.fromOffset(88,44),UDim2.new(.5,0,1,-80))
local sidearm=button("Sidearm",UDim2.fromOffset(120,32),UDim2.new(.5,0,1,-72))
local primary=button("Primary",UDim2.fromOffset(120,32),UDim2.new(.5,0,1,-72))
local function touch() return UIS.TouchEnabled and UIS.PreferredInput==Enum.PreferredInput.Touch end
local function action(name,slot)
	if inventory.Enabled or UIS:GetFocusedTextBox() then return end
	remote:FireServer(name,slot)
end
local function refresh()
	local held=player:GetAttribute("SMHeldId") or ""
	local kind=player:GetAttribute("SMHeldKind") or ""
	local editing=inventory.Enabled
	gui.Enabled=not editing
	gui.DisplayOrder=5
	local mobile=touch()
	local unit,gap=Layout.Metrics(gui)
	local width=mobile and math.min(unit,math.max(30,math.floor((gui.AbsoluteSize.X-2*(2*unit+30))/5)-4)) or math.min(68,math.max(44,(gui.AbsoluteSize.X-40)/5-4))
	for i,b in ipairs(slots) do
		local id=player:GetAttribute("SMHotbarId"..i) or ""
		local name=player:GetAttribute("SMHotbarName"..i) or ""
		b.Size=UDim2.fromOffset(width,mobile and unit or 56)
		b.BackgroundTransparency=mobile and (id~="" and id==held and .28 or .65) or .15
		b.Position=UDim2.new(.5,(i-3)*(width+4),1,-12)
		b.BackgroundColor3=id~="" and id==held and Theme.Active or Theme.Button
		b.Text=tostring(i).."\n"..(name~="" and (mobile and (name=="Armor Plate" and "Plate" or name=="Heavy Revolver" and "Rev." or name=="9mm Pistol" and "9mm" or name=="Test Rifle" and "Rifle" or name) or name) or "+")
		b.TextSize=mobile and 10 or 11
		b.Visible=true
		b.Active=not editing
	end
	local pistol=player:GetAttribute("SMSidearmId") or ""
	local pistolName=player:GetAttribute("SMSidearmName") or ""
	sidearm.Visible=not editing and pistol~=""
	sidearm.BackgroundColor3=pistol~="" and pistol==held and Theme.Active or Theme.Button
	sidearm.Size=UDim2.fromOffset(math.max(112,width*2+4),touch() and 44 or 32)
	sidearm.TextSize=11
	sidearm.Text=(touch() and "SIDEARM" or "Q  |  SIDEARM").."\n"..pistolName
	-- Match hotbar active tint: highlighted means drawn.
	sidearm.Active=not editing
	local rifle=player:GetAttribute("SMPrimaryId") or ""
	primary.Visible=not editing and rifle~=""
	primary.Size=sidearm.Size;primary.TextSize=11
	primary.Text=(touch() and "PRIMARY" or "E  |  PRIMARY").."\n"..(player:GetAttribute("SMPrimaryName") or "")
	primary.BackgroundColor3=rifle~="" and rifle==held and Theme.Active or Theme.Button
	primary.Active=not editing
	local both=sidearm.Visible and primary.Visible
	local offset=(sidearm.Size.X.Offset+4)/2
	sidearm.Position=UDim2.new(.5,both and -offset or 0,1,-72)
	primary.Position=UDim2.new(.5,both and offset or 0,1,-72)
	use.Position=UDim2.new(.5,0,1,(sidearm.Visible or primary.Visible) and (touch() and -120 or -108) or -80)
	use.Visible=not editing and (kind=="Flashlight" or kind=="ArmorPlate")
	use.Text=kind=="ArmorPlate" and (touch() and "PLATE" or "[LMB] Plate") or (touch() and "LIGHT" or "[L] Light")
	if mobile then
		-- One row, only occupied shortcuts. Inventory is the editor for empty slots.
		local visible={}
		if sidearm.Visible then table.insert(visible,{button=sidearm,id=pistol,label="SIDE"}) end
		if primary.Visible then table.insert(visible,{button=primary,id=rifle,label="RIFLE"}) end
		for i,b in ipairs(slots) do
			local id=player:GetAttribute("SMHotbarId"..i) or ""
			b.Visible=id~=""
			if b.Visible then table.insert(visible,{button=b,id=id,label=nil}) end
		end
		local w=math.min(unit,math.max(28,math.floor((gui.AbsoluteSize.X*.48)/math.max(1,#visible))-5))
		for i,entry in ipairs(visible) do
			local b=entry.button
			b.Size=UDim2.fromOffset(w,unit)
			b.Position=UDim2.new(.5,(i-(#visible+1)/2)*(w+5),1,-gap)
			b.BackgroundTransparency=entry.id==held and .28 or .78
			b.TextSize=10
			if entry.label then b.Text=entry.label end
		end
		Layout.Place(gui,use,"Use");Layout.Style(use,false);use.TextSize=10
	else
		use.AnchorPoint=Vector2.new(.5,1);use.Size=UDim2.fromOffset(88,44);use.BackgroundTransparency=.15
		sidearm.BackgroundTransparency=.15;primary.BackgroundTransparency=.15
	end
end
for i=1,5 do
	local b=button("HotbarSlot"..i,UDim2.fromOffset(68,56),UDim2.new(.5,(i-3)*72,1,-12))
	slots[i]=b
	b.Activated:Connect(function() action("Slot",i) end)
	CAS:BindActionAtPriority("SMHeldSlot"..i,function(_,state)
		if inventory.Enabled or UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
		if state==Enum.UserInputState.Begin then action("Slot",i) end
		return Enum.ContextActionResult.Sink
	end,false,Enum.ContextActionPriority.High.Value+2,keys[i])
	for _,prefix in ipairs({"SMHotbarId","SMHotbarName"}) do
		player:GetAttributeChangedSignal(prefix..i):Connect(refresh)
	end
end
sidearm.Activated:Connect(function() action("Sidearm") end)
CAS:BindActionAtPriority("SMHeldSidearm",function(_,state)
	if inventory.Enabled or UIS:GetFocusedTextBox() or (player:GetAttribute("SMSidearmId") or "")=="" then return Enum.ContextActionResult.Pass end
	if state==Enum.UserInputState.Begin then action("Sidearm") end
	return Enum.ContextActionResult.Sink
end,false,Enum.ContextActionPriority.High.Value+2,Enum.KeyCode.Q)
primary.Activated:Connect(function() action("Primary") end)
CAS:BindActionAtPriority("SMHeldPrimary",function(_,state)
	if inventory.Enabled or UIS:GetFocusedTextBox() or (player:GetAttribute("SMPrimaryId") or "")=="" then return Enum.ContextActionResult.Pass end
	if state==Enum.UserInputState.Begin then action("Primary") end
	return Enum.ContextActionResult.Sink
end,false,Enum.ContextActionPriority.High.Value+2,Enum.KeyCode.E)
use.Activated:Connect(function() if Input.CanLook() then action("Use") end end)
UIS.InputBegan:Connect(function(input,processed)
	if not processed and not touch() and Input.CanLook() and input.UserInputType==Enum.UserInputType.MouseButton1 and player:GetAttribute("SMHeldKind")=="ArmorPlate" then action("Use") end
end)
CAS:BindActionAtPriority("SMHeldUse",function(_,state)
	if inventory.Enabled or UIS:GetFocusedTextBox() or player:GetAttribute("SMHeldKind")~="Flashlight" then return Enum.ContextActionResult.Pass end
	if state==Enum.UserInputState.Begin then action("Use") end
	return Enum.ContextActionResult.Sink
end,false,Enum.ContextActionPriority.High.Value+2,Enum.KeyCode.L)
for _,attribute in ipairs({"SMHeldId","SMHeldKind","SMSidearmId","SMSidearmName","SMPrimaryId","SMPrimaryName"}) do player:GetAttributeChangedSignal(attribute):Connect(refresh) end
inventory:GetPropertyChangedSignal("Enabled"):Connect(refresh)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh)
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
refresh()
