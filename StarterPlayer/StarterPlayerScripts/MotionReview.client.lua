local run=game:GetService("RunService")
local player=game.Players.LocalPlayer
if not run:IsStudio() or game.PlaceId~=133351465612805 or player.UserId~=game.CreatorId then return end
local rs=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local index=require(rs:WaitForChild("MotionIndex"))
local data=require(rs:WaitForChild("MotionData"))
local sampler=require(rs:WaitForChild("MotionSampler"))
local remote=rs:WaitForChild("SMReview")
local uploads=require(rs:WaitForChild("MotionUploads"))
local gui=Instance.new("ScreenGui")
gui.Name="SMAnimationReview"
gui.DisplayOrder=100
gui.ResetOnSpawn=false
gui.Enabled=false
gui.Parent=player:WaitForChild("PlayerGui")

local function widget(parent,class,label,x,y,w,h)
	local obj=Instance.new(class)
	obj.Position=UDim2.fromScale(x,y)
	obj.Size=UDim2.fromScale(w,h)
	obj.BackgroundColor3=Color3.fromRGB(29,39,47)
	obj.BorderSizePixel=0
	if label then
		obj.Text=label
		obj.Font=Enum.Font.GothamMedium
		obj.TextSize=13
		obj.TextColor3=Color3.fromRGB(218,238,230)
		obj.TextWrapped=true
	end
	obj.Parent=parent
	return obj
end
local panel=widget(gui,"Frame",nil,.05,.05,.90,.90)
panel.BackgroundColor3=Color3.fromRGB(12,19,23)
widget(panel,"TextLabel","SAINT MERCER    /    R15   •   STUDIO ONLY    •    [ / ] punch    B guard    N block    F8 close",.02,.02,.96,.07)
local box=widget(panel,"TextBox","",.02,.11,.36,.07)
box.PlaceholderText="Filter by name, category or status"
local list=widget(panel,"ScrollingFrame",nil,.02,.20,.36,.77)
list.ScrollBarThickness=5
local view=widget(panel,"ViewportFrame",nil,.4,.11,.58,.62)
view.Ambient=Color3.fromRGB(170,175,190)
view.LightColor=Color3.fromRGB(255,235,208)
local cam=Instance.new("Camera",view)
cam.FieldOfView=42
view.CurrentCamera=cam
local world=Instance.new("WorldModel",view)
local status=widget(panel,"TextLabel","Choose a clip. Equip a prop before opening to copy it.",.4,.75,.58,.11)
local rig,joints,track,clip,selected,base
local looping,elapsed,token,angle=false,0,0,0
local function rotate()
	cam.CFrame=CFrame.lookAt(Vector3.new(11*math.sin(angle),1,-11*math.cos(angle)),Vector3.new(0,-.4,0))
end
rotate()
local function stop()
	if selected then status.Text="Stopped • "..selected[1] end
	token+=1
	if track then track:Stop(0);track:Destroy();track=nil end
	clip,base=nil,nil
	if joints then for _,joint in joints do joint.Transform=CFrame.identity end end
end
local function clone()
	stop()
	rig,joints=nil,nil
	world:ClearAllChildren()
	local char=player.Character
	if not char then return end
	local old=char.Archivable
	char.Archivable=true
	rig=char:Clone()
	char.Archivable=old
	for _,obj in rig:GetDescendants() do
		if obj:IsA("LuaSourceContainer") or obj:IsA("Sound") or obj:IsA("ParticleEmitter") then obj:Destroy()
		elseif obj:IsA("BasePart") then obj.CanCollide=false;obj.LocalTransparencyModifier=0 end
	end
	rig.HumanoidRootPart.Anchored=true
	rig:PivotTo(CFrame.identity)
	rig.HumanoidRootPart.CFrame=CFrame.identity
	rig.Parent=world
	joints=sampler.rig(rig)
	stop()
end
local loopButton
local function play(row)
	stop()
	local id=token
	selected=row
	elapsed=0
	looping=row[6]
	loopButton.Text=looping and "Loop on" or "Loop off"
	status.Text=row[1].."  •  "..row[4].."  •  "..(row[5]~="" and row[5] or "local pose").."  •  1×"
	if not rig then status.Text="Wait for spawn and reopen";return end
	local ok,err=pcall(function()
		if row[4]=="blocked" then status.Text="Unavailable • "..row[5].." • asset not found";return end
		local asset=uploads[row[1]] or row[5]
		if asset~="" then
			status.Text=row[1].."  •  "..row[4].."  •  "..asset.."  •  1×"
			local anim=Instance.new("Animation")
			anim.AnimationId="rbxassetid://"..asset
			track=rig.Humanoid.Animator:LoadAnimation(anim)
			anim:Destroy()
			track.Looped=looping
			track:Play(0)
			task.delay(5,function()
				if token==id and track and track.Length==0 then status.Text="Unavailable asset "..asset end
			end)
		else
			local encoded=row[2]=="JogV2" and require(rs.JogV2).data or row[4]=="packed hook" and data[row[2]] or remote:InvokeServer(row[1])
			if token~=id then return end
			clip=sampler.decode(assert(encoded,"No preview data"))
			local prefix=row[2]:match("^(%a+LeanLeft)") or row[2]:match("^(%a+LeanRight)")
			local key=prefix and row[3]:find("Arms") and prefix or row[3]:match("^Prone%a+") and "ProneIdle"
			if key and data[key] then base=sampler.decode(data[key]) end
		end
	end)
	if not ok and id==token then status.Text="Unavailable • "..tostring(err) end
end
local buttons={}
for _,row in index do
	local button=widget(list,"TextButton",(row[2]=="Jog" and "Jog V1 (archive)" or row[2]).."   /   "..row[3],0,0,1,0)
	button.Size=UDim2.new(1,-6,0,39)
	button.Activated:Connect(function() play(row) end)
	table.insert(buttons,button)
end
local function filter()
	local n=0
	for i,b in buttons do
		local row=index[i]
		b.Visible=(row[1].." "..row[3].." "..row[4]):lower():find(box.Text:lower(),1,true)~=nil
		if b.Visible then b.Position=UDim2.fromOffset(0,n*41);n+=1 end
	end
	list.CanvasPosition=Vector2.zero
	list.CanvasSize=UDim2.fromOffset(0,n*41)
end
box:GetPropertyChangedSignal("Text"):Connect(filter)
filter()
local function control(i,label,fn)
	local b=widget(panel,"TextButton",label,.4+.118*i,.88,.108,.09)
	b.Activated:Connect(fn)
	return b
end
control(0,"Replay",function() if selected then play(selected) end end)
control(1,"Stop",stop)
loopButton=control(2,"Loop",function()
	looping=not looping
	if track then track.Looped=looping end
	loopButton.Text=looping and "Loop on" or "Loop off"
end)
control(3,"Rotate",function() angle+=math.pi/4;rotate() end)
control(4,"Reset",clone)
UIS.InputBegan:Connect(function(input,processed)
	if gui.Enabled and not UIS:GetFocusedTextBox() then
		local key=({LeftBracket="PunchLeft",RightBracket="PunchRight",B="FistsDefense",N="BlockReactLeft"})[input.KeyCode.Name]
		if key then
			for _,row in index do
				if row[2]==key then play(row);return end
			end
		end
	end
	if input.KeyCode~=Enum.KeyCode.F8 or processed and not gui.Enabled then return end
	gui.Enabled=not gui.Enabled
	if gui.Enabled then clone() else stop();world:ClearAllChildren();rig,joints=nil,nil end
end)
run.PreSimulation:Connect(function(dt)
	if not clip or not gui.Enabled then return end
	elapsed+=dt
	local pose={}
	if base then sampler.sample(base,elapsed%base.length,pose) end
	sampler.sample(clip,looping and elapsed%clip.length or math.min(elapsed,clip.length),pose)
	for i,j in joints do j.Transform=pose[i] or CFrame.identity end
end)
