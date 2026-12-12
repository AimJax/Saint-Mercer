local Players=game:GetService("Players")
local PPS=game:GetService("ProximityPromptService")
local UIS=game:GetService("UserInputService")
local Theme=require(script.Parent:WaitForChild("UITheme"))
local pg=Players.LocalPlayer:WaitForChild("PlayerGui")
local active={}
local function remove(prompt)
	local entry=active[prompt]
	if not entry then return end
	active[prompt]=nil
	if entry.pressed then prompt:InputHoldEnd() end
	for _,connection in ipairs(entry.connections) do connection:Disconnect() end
	entry.gui:Destroy()
end
PPS.PromptHidden:Connect(remove)
PPS.PromptShown:Connect(function(prompt,inputType)
	if not prompt:GetAttribute("SMItemPrompt") or prompt.Style~=Enum.ProximityPromptStyle.Custom then return end
	remove(prompt)
	local touch=inputType==Enum.ProximityPromptInputType.Touch
	local billboard=Instance.new("BillboardGui")
	billboard.Name="SMItemPrompt"
	billboard.Adornee=prompt.Parent
	billboard.Size=UDim2.fromOffset(touch and 160 or 148,touch and 44 or 24)
	-- World-up clearance based on the actual rotated drop geometry.
	local part=prompt.Parent
	local top=0.5
	if part:IsA("BasePart") then
		local function topOf(p)
			local cf,size=p.CFrame,p.Size
			return p.Position.Y+0.5*(math.abs(cf.RightVector.Y)*size.X+math.abs(cf.UpVector.Y)*size.Y+math.abs(cf.LookVector.Y)*size.Z)
		end
		local highest=topOf(part)
		for _,child in ipairs(part:GetDescendants()) do
			if child:IsA("BasePart") then highest=math.max(highest,topOf(child)) end
		end
		top=highest-part.Position.Y
	end
	billboard.StudsOffsetWorldSpace=Vector3.new(0,top+0.25,0)
	billboard.SizeOffset=Vector2.new(0,0.5)
	billboard.AlwaysOnTop=true
	billboard.Active=true
	billboard.Parent=pg
	local button=Instance.new("TextButton")
	button.Size=UDim2.fromScale(1,1)
	button.BackgroundTransparency=1
	button.Text=""
	button.AutoButtonColor=false
	button.Parent=billboard
	local label=Instance.new("TextLabel")
	label.Size=UDim2.fromScale(1,1)
	label.BackgroundTransparency=1
	label.Font=Enum.Font.GothamMedium
	label.TextSize=12
	label.TextColor3=Theme.Text
	label.TextStrokeColor3=Theme.Panel
	label.TextStrokeTransparency=.15
	label.TextTruncate=Enum.TextTruncate.AtEnd
	label.TextXAlignment=Enum.TextXAlignment.Center
	label.TextYAlignment=Enum.TextYAlignment.Center
	local key=inputType==Enum.ProximityPromptInputType.Gamepad and prompt.GamepadKeyCode.Name or prompt.KeyboardKeyCode.Name
	label.Text=(touch and "+  " or "["..key.."]  ")..prompt.ObjectText
	label.Parent=button
	local entry={gui=billboard,connections={},pressed=false}
	active[prompt]=entry
	local function release()
		if entry.pressed then entry.pressed=false;prompt:InputHoldEnd() end
	end
	table.insert(entry.connections,button.InputBegan:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then
			if not entry.pressed then entry.pressed=true;prompt:InputHoldBegin() end
		end
	end))
	table.insert(entry.connections,UIS.InputEnded:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then release() end
	end))
	table.insert(entry.connections,prompt.Destroying:Connect(function() remove(prompt) end))
end)
