-- Shared mobile layout. All coordinates use the same CoreUISafeInsets area.
local Layout={}
function Layout.Metrics(gui)
	local w,h=gui.AbsoluteSize.X,gui.AbsoluteSize.Y
	local short=math.min(w,h)
	local unit=math.clamp(math.floor(short*.105),36,48)
	return unit,math.max(8,math.floor(unit*.22))
end
function Layout.Place(gui,button,kind)
	local u,g=Layout.Metrics(gui)
	local size=u
	local x,y=g,g
	if kind=="Fire" or kind=="Use" then size=u+12;x=g;y=2*u+3*g
	elseif kind=="Aim" then x=u+2*g;y=2*u+3*g
	elseif kind=="Sprint" then x=g;y=u+2*g
	elseif kind=="Crouch" then x=u+2*g;y=u+2*g
	elseif kind=="Inventory" then
		button.AnchorPoint=Vector2.new(1,0);button.Size=UDim2.fromOffset(u,u);button.Position=UDim2.new(1,-g,0,g);return
	elseif kind=="Walk" then
		button.AnchorPoint=Vector2.new(0,1);button.Size=UDim2.fromOffset(u,u);button.Position=UDim2.new(0,g,1,-(3*u+4*g));return
	end
	button.AnchorPoint=Vector2.new(1,1)
	button.Size=UDim2.fromOffset(size,size)
	button.Position=UDim2.new(1,-x,1,-y)
end
function Layout.Style(button,active)
	button.BackgroundTransparency=active and .28 or .60
	button.BorderSizePixel=0
	local corner=button:FindFirstChildOfClass("UICorner")
	if not corner then corner=Instance.new("UICorner");corner.Parent=button end
	corner.CornerRadius=UDim.new(.5,0)
end
return table.freeze(Layout)
