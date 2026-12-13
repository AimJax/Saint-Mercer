local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local Debris=game:GetService("Debris")
local player=Players.LocalPlayer
local Input=require(script.Parent:WaitForChild("InputController"))
local Weapon=require(script.Parent:WaitForChild("WeaponState"))
local State=require(script.Parent:WaitForChild("CharacterState"))
local Profiles=require(RS:WaitForChild("WeaponDefinitions"))
local remote=RS:WaitForChild("SMWeaponFire")
local gui=Instance.new("ScreenGui")
gui.Name="SMFireControls";gui.ResetOnSpawn=false;gui.IgnoreGuiInset=true;gui.DisplayOrder=6;gui.Parent=player:WaitForChild("PlayerGui")
local fire=Instance.new("TextButton")
fire.Name="Fire";fire.AnchorPoint=Vector2.new(1,1);fire.Position=UDim2.new(1,-24,.57,0);fire.Size=UDim2.fromOffset(64,52)
fire.BackgroundColor3=Color3.fromRGB(58,65,57);fire.TextColor3=Color3.fromRGB(230,230,220);fire.Font=Enum.Font.GothamMedium;fire.TextSize=13;fire.Text="FIRE";fire.Visible=false;fire.Parent=gui
local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,4);corner.Parent=fire
local reticle=Instance.new("Frame")
reticle.Name="Reticle";reticle.AnchorPoint=Vector2.new(.5,.5);reticle.Position=UDim2.fromScale(.5,.5);reticle.Size=UDim2.fromOffset(4,4);reticle.BorderSizePixel=0;reticle.BackgroundColor3=Color3.fromRGB(235,235,225);reticle.Visible=false;reticle.Parent=gui
local round=Instance.new("UICorner");round.CornerRadius=UDim.new(1,0);round.Parent=reticle
local arms={}
for i=1,4 do
	local mark=Instance.new("Frame")
	mark.Name="SpreadMark"..i;mark.AnchorPoint=Vector2.new(.5,.5)
	mark.BackgroundColor3=reticle.BackgroundColor3;mark.BorderSizePixel=0
	mark.Size=i<=2 and UDim2.fromOffset(5,1) or UDim2.fromOffset(1,5)
	mark.Parent=reticle;arms[i]=mark
end
local bloom=0
local gap=6
local nextFire=0
local function allowed()
	local char=player.Character
	local h=char and char:FindFirstChildOfClass("Humanoid")
	local profile=Profiles[player:GetAttribute("SMHeldWeaponProfile") or ""]
	return profile and Input.CanLook() and Weapon.IsAiming() and State.Resolve(h,false,os.clock())=="Grounded",profile
end
local function request()
	local ok,profile=allowed()
	local camera=workspace.CurrentCamera
	local id=player:GetAttribute("SMHeldId")
	if not ok or not camera or not id or id=="" or os.clock()<nextFire then return end
	nextFire=os.clock()+profile.FireInterval
	local ray=camera:ViewportPointToRay(camera.ViewportSize.X/2,camera.ViewportSize.Y/2)
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances={player.Character}
	local hit=workspace:Raycast(ray.Origin,ray.Direction*300,params)
	remote:FireServer(id,hit and hit.Position or ray.Origin+ray.Direction*300)
end
UIS.InputBegan:Connect(function(input,processed)
	if not processed and not Input.IsTouch() and input.UserInputType==Enum.UserInputType.MouseButton1 then request() end
end)
fire.Activated:Connect(request)
RunService.Heartbeat:Connect(function(dt)
	local ok,profile=allowed()
	reticle.Visible=not not ok
	fire.Visible=not not ok and Input.IsTouch()
	if not ok then bloom=0;gap=6;return end
	local char=player.Character
	local h=char and char:FindFirstChildOfClass("Humanoid")
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local speed=root and root.AssemblyLinearVelocity or Vector3.zero
	local movement=math.min(Vector3.new(speed.X,0,speed.Z).Magnitude,8)
	local crouch=h and h:GetAttribute("SMCrouched")==true
	bloom*=math.exp(-dt*3/profile.AimRecovery)
	local target=(crouch and 4 or 6)+movement*.8+bloom
	gap+=(target-gap)*(1-math.exp(-18*dt))
	arms[1].Position=UDim2.new(.5,-gap,.5,0)
	arms[2].Position=UDim2.new(.5,gap,.5,0)
	arms[3].Position=UDim2.new(.5,0,.5,-gap)
	arms[4].Position=UDim2.new(.5,0,.5,gap)
end)
local kick=0
local decay=10
player.CharacterRemoving:Connect(function() kick=0;nextFire=0 end)
RunService:BindToRenderStep("SMFireRecoil",Enum.RenderPriority.Camera.Value+1,function(dt)
	if not Input.CanLook() or not Weapon.IsAiming() then kick=0;return end
	local camera=workspace.CurrentCamera
	if camera and kick>.001 then
		camera.CFrame*=CFrame.Angles(math.rad(kick),0,0)
		kick*=math.exp(-decay*dt)
	end
end)
-- Cosmetic feedback only. No changes to server damage or shot trajectory.
local function visualPart(size,color,cf,lifetime)
	local p=Instance.new("Part")
	p.Name="SMShotEffect";p.Size=size;p.Color=color;p.Material=Enum.Material.Neon
	p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.CFrame=cf;p.Parent=workspace
	Debris:AddItem(p,lifetime)
	return p
end
local function particles(position,direction,material)
	local anchor=visualPart(Vector3.new(.05,.05,.05),Color3.new(1,1,1),CFrame.lookAt(position,position+direction),.6)
	anchor.Transparency=1
	local emitter=Instance.new("ParticleEmitter")
	emitter.Rate=0;emitter.Texture="rbxasset://textures/particles/sparkles_main.dds"
	emitter.EmissionDirection=Enum.NormalId.Front;emitter.SpreadAngle=Vector2.new(45,45)
	emitter.Lifetime=NumberRange.new(.12,.35);emitter.Speed=NumberRange.new(2,7)
	emitter.Acceleration=Vector3.new(0,-12,0);emitter.Drag=4
	emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.09),NumberSequenceKeypoint.new(1,0)})
	emitter.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.1),NumberSequenceKeypoint.new(1,1)})
	local metal=material==Enum.Material.Metal or material==Enum.Material.DiamondPlate or material==Enum.Material.CorrodedMetal
	local wood=material==Enum.Material.Wood or material==Enum.Material.WoodPlanks
	emitter.Color=ColorSequence.new(metal and Color3.fromRGB(255,190,90) or wood and Color3.fromRGB(148,111,76) or Color3.fromRGB(174,168,154))
	emitter.LightEmission=metal and 1 or 0
	emitter.Parent=anchor;emitter:Emit(metal and 9 or 5)
end
-- Apply additive shoulder motion after the Animator, without touching the waist or legs.
local impulses={}
local applied={}
local function removeOffsets()
	for joint,offset in pairs(applied) do
		if joint.Parent then joint.Transform=joint.Transform*offset:Inverse() end
	end
	table.clear(applied)
end
RunService.PreAnimation:Connect(removeOffsets)
RunService.PreSimulation:Connect(function(dt)
	for shooter,recoil in pairs(impulses) do
		local char=shooter.Character
		local h=char and char:FindFirstChildOfClass("Humanoid")
		if char~=recoil.character or not h or h.Health<=0 or h:GetAttribute("SMRagdolled") or shooter:GetAttribute("SMHeldId")~=recoil.id or shooter:GetAttribute("SMWeaponState")~="Aiming" then
			impulses[shooter]=nil
			continue
		end
		recoil.amount*=math.exp(-dt*recoil.decay)
		if recoil.amount<.05 then impulses[shooter]=nil;continue end
		for _,joint in ipairs(recoil.joints) do
			if joint.Parent then
				local offset=CFrame.Angles(math.rad(-recoil.amount),0,0)
				joint.Transform*=offset
				applied[joint]=offset
			end
		end
	end
end)
Players.PlayerRemoving:Connect(function(shooter) impulses[shooter]=nil end)
remote.OnClientEvent:Connect(function(shooter,id,key,origin,endpoint,hit,normal,material)
	local profile=Profiles[key]
	if not profile then return end
	if shooter==player and player:GetAttribute("SMHeldId")==id then
		kick=math.min(kick+profile.Recoil*1.8,12)
		decay=3/profile.AimRecovery
		bloom=math.min(bloom+profile.Recoil*5,22)
	end
	local char=shooter.Character
	if char and shooter:GetAttribute("SMHeldId")==id then
		local recoil=impulses[shooter]
		if not recoil or recoil.character~=char or recoil.id~=id then
			local joints={}
			for _,joint in ipairs(char:GetDescendants()) do
				if (joint.Name=="RightShoulder" or joint.Name=="LeftShoulder") and joint:IsA("Motor6D") then table.insert(joints,joint) end
			end
			recoil={character=char,id=id,amount=0,joints=joints,decay=3/profile.AimRecovery}
			impulses[shooter]=recoil
		end
		recoil.amount=math.min(recoil.amount+profile.Recoil*3,16)
	end
	local delta=endpoint-origin
	if delta.Magnitude<.01 then return end
	local direction=delta.Unit
	local size=profile.FlashScale
	local cf=CFrame.lookAt(origin,origin+direction)
	local flash=visualPart(Vector3.new(.11*size,.11*size,.55*size),Color3.fromRGB(255,225,130),cf*CFrame.new(0,0,-.22*size),.045)
	for i=1,3 do
		visualPart(Vector3.new(.06*size,.32*size,.22*size),Color3.fromRGB(255,170,55),cf*CFrame.Angles(0,0,i*math.pi/3)*CFrame.new(0,0,-.12*size),.04)
	end
	local light=Instance.new("PointLight");light.Color=flash.Color;light.Range=7*size;light.Brightness=2;light.Parent=flash
	local length=math.min(delta.Magnitude,6)
	if length>.2 then
		local trace=visualPart(Vector3.new(.025,.025,length),Color3.fromRGB(255,223,155),CFrame.lookAt(endpoint-direction*length/2,endpoint),.035)
		trace.Transparency=.45
	end
	if hit then particles(endpoint+(normal or -direction)*.025,(normal and normal.Magnitude>.1) and normal or -direction,material) end
end)
