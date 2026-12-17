local Bind=require(game:GetService("ReplicatedStorage"):WaitForChild("MercerBindings"))
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer
local Input=require(script.Parent:WaitForChild("InputController"))
local CharacterState=require(script.Parent:WaitForChild("CharacterState"))
local Weapon=require(script.Parent:WaitForChild("WeaponState"))
local Theme=require(script.Parent:WaitForChild("UITheme"))
local Layout=require(script.Parent:WaitForChild("MobileHUDLayout"))
local remote=RS:WaitForChild("SMWeaponStance")
local gui=Instance.new("ScreenGui")
gui.Name="SMWeaponControls";gui.ResetOnSpawn=false;gui.DisplayOrder=6;gui.Parent=player:WaitForChild("PlayerGui")
local aim=Instance.new("TextButton")
aim.Name="Aim";aim.AnchorPoint=Vector2.new(1,1);aim.Position=UDim2.new(1,-24, .43,0)
aim.Size=UDim2.fromOffset(64,52);aim.BackgroundColor3=Theme.Button;aim.BackgroundTransparency=.15
aim.TextColor3=Theme.Text;aim.TextSize=13;aim.Font=Enum.Font.GothamMedium;aim.Text="AIM";aim.AutoButtonColor=false;aim.Visible=false;aim.Parent=gui
local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,4);corner.Parent=aim
gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
gui.ClipToDeviceSafeArea=true
local function layout() Layout.Place(gui,aim,"Aim");Layout.Style(aim,false) end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()
local requested=false
local studio=RunService:IsStudio()
local lastId,lastState,lastCharacter
local lastSend=0
local function firearm()
	local kind=player:GetAttribute("SMHeldKind")
	return kind=="Pistol" or kind=="Rifle"
end
CAS:BindActionAtPriority("SMAim",function(_,state)
	if state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then requested=false end
	if not firearm() or not Input.CanLook() or Input.IsTouch() then return Enum.ContextActionResult.Pass end
	if state==Enum.UserInputState.Begin then requested=true end
	return Enum.ContextActionResult.Sink
end,false,Enum.ContextActionPriority.High.Value+3,Bind.Aim)
aim.Activated:Connect(function()
	if firearm() and Input.CanLook() then requested=not requested end
end)
UIS.WindowFocusReleased:Connect(function() requested=false end)
player.CharacterRemoving:Connect(function() requested=false;Weapon.Set("Holstered") end)
RunService:BindToRenderStep("SMWeaponHandling",Enum.RenderPriority.Camera.Value-1,function()
	local char=player.Character
	local h=char and char:FindFirstChildOfClass("Humanoid")
	local id=player:GetAttribute("SMHeldId") or ""
	local valid=firearm() and id~="" and h and h.Health>0
	local resolved=CharacterState.Resolve(h,not Input.CanLook(),os.clock())
	local grounded=resolved=="Grounded"
	local transitioning=player:GetAttribute("SMWeaponTransition")~=nil
	local _,sprint=Input.GetGait()
	local crouched=h and h:GetAttribute("SMCrouched")==true
	if crouched or not h or h:GetAttribute("SMExhausted") or h.MoveDirection.Magnitude<=.05 then sprint=false end
	if id~=lastId or char~=lastCharacter or not valid or not grounded or sprint or transitioning then requested=false end
	-- The opt-in multi-client fixture controls the regular ADS input latch.
	if studio and Weapon.TestAim and valid and grounded and not transitioning and not sprint then requested=true end
	local state="Holstered"
	if valid and resolved~="Dead" and resolved~="Incapacitated" and resolved~="Seated" and resolved~="Swimming" and resolved~="Climbing" then
		state="LowReady"
		if grounded and sprint and not crouched and h.MoveDirection.Magnitude>.05 then state="Sprint"
		elseif grounded and requested and not transitioning then state="Aiming" end
	end
	Weapon.Set(state)
	aim.Visible=valid and grounded and Input.IsTouch() and not sprint and not transitioning
	aim.BackgroundColor3=state=="Aiming" and Theme.Active or Theme.Button
	aim.Text=state=="Aiming" and "ADS" or "AIM"
	aim.BackgroundTransparency=state=="Aiming" and .28 or .60
	local now=os.clock()
	if valid and not transitioning and (state~=lastState or id~=lastId or char~=lastCharacter or now-lastSend>.5) then
		if state~="Holstered" then remote:FireServer(id,state) end
		lastSend=now
	end
	lastId,lastState,lastCharacter=id,state,char
end)
