local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local Theme=require(script.Parent:WaitForChild("UITheme"))
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local inventory=pg:WaitForChild("SMInventoryUI")
local remote=RS:WaitForChild("SMHeldAction",15)
if not remote then warn("[HeldItem] Missing SMHeldAction");return end
local gui=Instance.new("ScreenGui")
gui.Name="SMHeldControls";gui.ResetOnSpawn=false;gui.DisplayOrder=5;gui.Parent=pg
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
local ready=button("ReadyItem",UDim2.fromOffset(156,48),UDim2.new(.5,0,1,-18))
local use=button("Use",UDim2.fromOffset(76,48),UDim2.new(.5,126,1,-18))
local function touch() return UIS.TouchEnabled and UIS.PreferredInput==Enum.PreferredInput.Touch end
local function refresh()
	local name=player:GetAttribute("SMReadyItem") or ""
	local held=player:GetAttribute("SMHeldItem") or ""
	local kind=player:GetAttribute("SMHeldKind") or ""
	gui.Enabled=not inventory.Enabled
	ready.Visible=name~=""
	ready.BackgroundColor3=held~="" and Theme.Active or Theme.Button
	ready.Text=(touch() and "" or "[1] ")..name.."\n"..(held~="" and "Holster" or "Draw")
	use.Visible=held~="" and kind=="Flashlight"
	use.Text=touch() and "Toggle light" or "[L] Light"
end
local function action(name)
	if inventory.Enabled or UIS:GetFocusedTextBox() then return end
	remote:FireServer(name)
end
ready.Activated:Connect(function() action("Toggle") end)
use.Activated:Connect(function() action("Use") end)
CAS:BindActionAtPriority("SMHeldToggle",function(_,state)
	if inventory.Enabled or UIS:GetFocusedTextBox() or (player:GetAttribute("SMReadyItem") or "")=="" then return Enum.ContextActionResult.Pass end
	if state==Enum.UserInputState.Begin then action("Toggle") end
	return Enum.ContextActionResult.Sink
end,false,Enum.ContextActionPriority.High.Value+2,Enum.KeyCode.One)
CAS:BindActionAtPriority("SMHeldUse",function(_,state)
	if inventory.Enabled or UIS:GetFocusedTextBox() or player:GetAttribute("SMHeldKind")~="Flashlight" then return Enum.ContextActionResult.Pass end
	if state==Enum.UserInputState.Begin then action("Use") end
	return Enum.ContextActionResult.Sink
end,false,Enum.ContextActionPriority.High.Value+2,Enum.KeyCode.L)
for _,attribute in ipairs({"SMReadyItem","SMHeldItem","SMHeldKind"}) do player:GetAttributeChangedSignal(attribute):Connect(refresh) end
inventory:GetPropertyChangedSignal("Enabled"):Connect(refresh)
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
refresh()
