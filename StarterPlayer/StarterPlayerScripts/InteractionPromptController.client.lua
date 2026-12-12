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
	if entry.anchor then entry.anchor:Destroy() end
end
PPS.PromptHidden:Connect(remove)
PPS.PromptShown:Connect(function(prompt,inputType)
	if not prompt:GetAttribute("SMItemPrompt") or prompt.Style~=Enum.ProximityPromptStyle.Custom then return end
	remove(prompt)
	local touch=inputType==Enum.ProximityPromptInputType.Touch or (UIS.TouchEnabled and UIS.PreferredInput==Enum.PreferredInput.Touch)
	local inspect=prompt:GetAttribute("SMInspect")==true
	local billboard=Instance.new("BillboardGui")
	billboard.Name="SMItemPrompt"
	billboard.Adornee=prompt.Parent
	billboard.Size=UDim2.fromOffset(touch and 160 or 148,touch and 44 or 24)
	-- Project the center of the full asset onto the billboard, then lift
	-- it vertically in screen space so orbiting the camera cannot shift
	-- the label sideways relative to the asset.
	local part=prompt.Parent
	local anchor
	if part:IsA("BasePart") then
		local low=Vector3.new(math.huge,math.huge,math.huge)
		local high=-low
		local function include(p)
			local cf,size=p.CFrame,p.Size
			for _,x in ipairs({-1,1}) do
				for _,y in ipairs({-1,1}) do
					for _,z in ipairs({-1,1}) do
						local v=cf:PointToWorldSpace(Vector3.new(x*size.X,y*size.Y,z*size.Z)*.5)
						low=Vector3.new(math.min(low.X,v.X),math.min(low.Y,v.Y),math.min(low.Z,v.Z))
						high=Vector3.new(math.max(high.X,v.X),math.max(high.Y,v.Y),math.max(high.Z,v.Z))
					end
				end
			end
		end
		include(part)
		for _,child in ipairs(part:GetDescendants()) do
			if child:IsA("BasePart") then include(child) end
		end
		anchor=Instance.new("Attachment")
		anchor.Name="SMLocalPromptAnchor"
		anchor.Position=part.CFrame:PointToObjectSpace((low+high)*.5)
		anchor.Parent=part
		billboard.Adornee=anchor
	end
	billboard.StudsOffsetWorldSpace=Vector3.zero
	billboard.StudsOffset=Vector3.zero
	billboard.SizeOffset=Vector2.new(0,(touch and 1.0 or 1.65)+(inspect and 1.05 or 0))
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
	label.TextSize=touch and 15 or 12
	label.TextColor3=Theme.Text
	label.TextStrokeColor3=Theme.Panel
	label.TextStrokeTransparency=.15
	label.TextTruncate=Enum.TextTruncate.AtEnd
	label.TextXAlignment=Enum.TextXAlignment.Center
	label.TextYAlignment=Enum.TextYAlignment.Center
	local key=inputType==Enum.ProximityPromptInputType.Gamepad and prompt.GamepadKeyCode.Name or prompt.KeyboardKeyCode.Name
	label.Text=touch and (inspect and "Inspect bag" or "Pick up "..prompt.ObjectText) or "["..key.."]  "..(inspect and "Inspect" or prompt.ObjectText)
	if touch then
		button.BackgroundColor3=Theme.Panel
		button.BackgroundTransparency=.32
		local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,4);corner.Parent=button
	end
	label.Parent=button
	local entry={gui=billboard,anchor=anchor,connections={},pressed=false}
	active[prompt]=entry
	local function release()
		if entry.pressed then entry.pressed=false;prompt:InputHoldEnd() end
	end
	table.insert(entry.connections,button.InputBegan:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then
			if not entry.pressed then entry.pressed=true;entry.input=input;prompt:InputHoldBegin() end
		end
	end))
	table.insert(entry.connections,UIS.InputEnded:Connect(function(input)
		if input==entry.input or (entry.input and entry.input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseButton1) then release() end
	end))
	table.insert(entry.connections,prompt.Destroying:Connect(function() remove(prompt) end))
end)
