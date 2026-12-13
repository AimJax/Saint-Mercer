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
RunService.Heartbeat:Connect(function()
	local ok=allowed()
	reticle.Visible=not not ok
	fire.Visible=not not ok and Input.IsTouch()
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
local function effect(position,size,color,duration)
	local p=Instance.new("Part")
	p.Name="SMShotEffect";p.Shape=Enum.PartType.Ball;p.Size=Vector3.one*size;p.Color=color;p.Material=Enum.Material.Neon
	p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Position=position;p.Parent=workspace
	Debris:AddItem(p,duration)
	return p
end
remote.OnClientEvent:Connect(function(shooter,id,key,origin,endpoint,hit)
	local profile=Profiles[key]
	if not profile then return end
	if shooter==player and player:GetAttribute("SMHeldId")==id then
		kick=math.min(kick+profile.Recoil*1.8,12)
		decay=3/profile.AimRecovery
	end
	local flash=effect(origin,.22*profile.FlashScale,Color3.fromRGB(255,190,75),.045)
	local light=Instance.new("PointLight");light.Color=flash.Color;light.Range=7*profile.FlashScale;light.Brightness=2;light.Parent=flash
	if hit then effect(endpoint,.09,Color3.fromRGB(255,205,130),.09) end
end)
