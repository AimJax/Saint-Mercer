local run = game:GetService("RunService")
local input = game:GetService("UserInputService")
local player=game:GetService("Players").LocalPlayer
local gui=script.Parent
local toggle=Instance.new("TextButton")
toggle.Name="DiagnosticsToggle"
local function updateHint()
	local mobile=input.PreferredInput==Enum.PreferredInput.Touch
	toggle.Text=mobile and "QA" or "Diagnostics  [J]"
	toggle.Size=mobile and UDim2.fromOffset(36,30) or UDim2.fromOffset(148,48)
	toggle.BackgroundTransparency=mobile and .65 or 0
end
updateHint()
input:GetPropertyChangedSignal("PreferredInput"):Connect(updateHint)
toggle.Position=UDim2.fromOffset(8,8)
toggle.BackgroundColor3=Color3.fromRGB(40,50,55)
toggle.TextColor3=Color3.new(1,1,1)
toggle.Parent=gui
local label=Instance.new("TextLabel")
label.Name="Readout"
label.Size=UDim2.new(1,-16,0,184)
local limit=Instance.new("UISizeConstraint")
limit.MaxSize=Vector2.new(320,184)
limit.Parent=label
label.Position=UDim2.fromOffset(8,60)
label.BackgroundColor3=toggle.BackgroundColor3
label.TextColor3=toggle.TextColor3
label.TextWrapped=true
label.Visible=false
label.Parent=gui
local frames,elapsed=0,0
local performanceText="FPS: -- | Frame: -- ms"
run.RenderStepped:Connect(function(dt)
	frames+=1
	elapsed+=dt
	if elapsed>=.5 then
		performanceText=string.format("FPS: %.0f | Frame: %.1f ms",frames/elapsed,elapsed/frames*1000)
		frames,elapsed=0,0
	end
end)
local function characterText()
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return performanceText.."\nWaiting for character" end
	local pos,vel=hrp.Position,hrp.AssemblyLinearVelocity
	local attrs={}
	for _,instance in {player,char,hum} do
		for k,v in instance:GetAttributes() do table.insert(attrs,k.."="..tostring(v)) end
	end
	table.sort(attrs)
	return performanceText.."\n"..string.format("XYZ %.1f %.1f %.1f  |  %.1f st/s\n%s  |  %s\n%s",pos.X,pos.Y,pos.Z,Vector3.new(vel.X,0,vel.Z).Magnitude,hum:GetState().Name,hum.FloorMaterial.Name,table.concat(attrs,"  "))
end
require(gui.CrowdDiagnostics)(gui,label,characterText)
local function toggleDiagnostics()
	label.Visible=not label.Visible
end
toggle.Activated:Connect(toggleDiagnostics)
input.InputBegan:Connect(function(event, processed)
	if not processed and event.KeyCode == Enum.KeyCode.J and not input:GetFocusedTextBox() then
		toggleDiagnostics()
	end
end)
