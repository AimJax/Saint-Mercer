if not game.RunService:IsStudio() or game.PlaceId~=133351465612805 or game.UserInputService.TouchEnabled then return end
local p=game.Players.LocalPlayer
local Input=require(script.Parent.InputController)
local T=require(script.Parent.UITheme)
local B=require(game.ReplicatedStorage.MercerBindings)
local remote=game.ReplicatedStorage:WaitForChild("SMInventoryLab")
local gui=Instance.new("ScreenGui")
gui.Name="InventoryLab"
gui.ResetOnSpawn=false
gui.Enabled=false
gui.Parent=p.PlayerGui
local label=T.round(Instance.new("TextLabel"),9)
label.BackgroundColor3=T.Midnight label.TextColor3=T.Text label.TextSize=14 label.Font=T.Bold
label.AnchorPoint=Vector2.new(.5,0) label.Position=UDim2.new(.5,0,0,8)
label.Size=UDim2.fromOffset(682,36)
label.Parent=gui
local K=Enum.KeyCode
local keys={[B.Lab]="Enter",[K.Eight]="Empty",[K.Nine]="Sample",[K.Zero]="Full",[K.Minus]="Normal",[K.Equals]="Wear",[K.RightBracket]="Night"}
local before,busy
local hint="I  Exit    /    8  Empty    9  Sample    0  Full    -  Original    =  Wear plate    ]  Day or night"
game.ContextActionService:BindActionAtPriority("AfterHoursLab",function(_,state,i)
	local key=keys[i.KeyCode]
	if not Input.CanLook() or not gui.Enabled and key~="Enter" then return Enum.ContextActionResult.Pass end
	if state==Enum.UserInputState.Begin and not busy then
		if key=="Night" then
			game.Lighting.ClockTime=game.Lighting.ClockTime<6 and 14 or 1
		else
			if key=="Enter" and gui.Enabled then key="Exit" end
			busy=true
			local ok,result=pcall(remote.InvokeServer,remote,key)
			busy=false
			if ok and result==true then
				if key=="Enter" then before=game.Lighting.ClockTime gui.Enabled=true
				elseif key=="Exit" then game.Lighting.ClockTime=before gui.Enabled=false end
				label.Text=hint
			else label.Text=ok and result or "Try again" end
		end
	end
	return Enum.ContextActionResult.Sink
end,false,Enum.ContextActionPriority.High.Value+3,B.Lab,K.Eight,K.Nine,K.Zero,K.Minus,K.Equals,K.RightBracket)
p.PlayerGui:WaitForChild("SMInventoryUI"):GetPropertyChangedSignal("Enabled"):Connect(function()
	label.Visible=not p.PlayerGui.SMInventoryUI.Enabled
end)
