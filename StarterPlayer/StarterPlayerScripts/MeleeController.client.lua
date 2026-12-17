local rs=game.ReplicatedStorage
local p=game.Players.LocalPlayer
local input=require(script.Parent.InputController)
local state=require(script.Parent.CharacterState)
local bind=require(rs.MercerBindings)
local cfg=require(rs.MeleeConfig)
local pose=require(script.Parent.MeleePose)
local remote=rs:WaitForChild("SMMelee")
local user=game.UserInputService
local clock=function() return workspace:GetServerTimeNow() end
local untilTime,combo,queued,hold,guard,menu=0,0,false,nil,false,false
local function available(c,h)
	return input.CanLook() and h and state.Resolve(h,false,os.clock())=="Grounded"
		and not h:GetAttribute("SMCrouched") and not h:GetAttribute("SMProne")
		and (p:GetAttribute("SMHeldId") or "")=="" and not c:FindFirstChildOfClass("Tool")
		and not p:GetAttribute("SMReloadEnd") and not p:GetAttribute("SMWeaponTransition")
end
local function setGuard(c,h,value)
	if guard==value then return end
	guard=value
	h:SetAttribute("SMLocalGuard",value)
	remote:FireServer(value and "Guard" or "Down",c)
end
local function punch()
	local c=p.Character
	local h=c and c:FindFirstChildOfClass("Humanoid")
	if not available(c,h) or h:GetAttribute("SMExhausted") then return end
	local now=clock()
	if now<untilTime then
		if now>=untilTime-cfg.Buffer then queued=true end
		return
	end
	combo=now<=untilTime+cfg.Grace and combo%3+1 or 1
	local strike=cfg.Chain[combo]
	if (h:GetAttribute("SMStamina") or 0)<strike.Cost then return end
	input.ResetSprint()
	setGuard(c,h,false)
	untilTime=now+strike.Recovery
	pose.swing(c,combo,now)
	remote:FireServer("Punch",c)
end
local function begin(i,block)
	local c=p.Character
	local h=c and c:FindFirstChildOfClass("Humanoid")
	if not available(c,h) then return end
	if block then hold=i input.ResetSprint() else punch() end
end
user.InputBegan:Connect(function(i,processed)
	if not processed and not game.UserInputService:IsKeyDown(bind.Interact) and not input.IsTouch() and (i.UserInputType==bind.Fire or i.UserInputType==bind.Aim) then
		begin(i,i.UserInputType==bind.Aim)
	end
end)
user.InputEnded:Connect(function(i)
	if i==hold or i.UserInputType==bind.Aim then hold=nil end
end)
local gui=Instance.new("ScreenGui")
gui.Name="SMHands"
gui.ResetOnSpawn=false
gui.Enabled=false
gui.Parent=p.PlayerGui
local layout=require(script.Parent.MobileHUDLayout)
local theme=require(script.Parent.UITheme)
local function button(kind,label)
	local b=Instance.new("TextButton")
	b.Name=label b.Text=label b.Font=Enum.Font.GothamMedium b.TextSize=12
	b.TextColor3=theme.Text b.BackgroundColor3=theme.Button b.Parent=gui
	local function place() layout.Place(gui,b,kind) end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place() layout.Style(b,false)
	b.InputBegan:Connect(function(i)
		if i.UserInputType==Enum.UserInputType.Touch then begin(i,kind=="Aim") end
	end)
	return b
end
button("Fire","HIT")
local shield=button("Aim","GUARD")
local function audio(c,name)
	local r=c:FindFirstChild("HumanoidRootPart")
	if not r or not workspace.CurrentCamera or (workspace.CurrentCamera.CFrame.Position-r.Position).Magnitude>55 then return end
	local s=Instance.new("Sound")
	s.SoundId=cfg.Sounds[name]
	s.RollOffMaxDistance=48
	s.RollOffMinDistance=6
	s.Volume=name=="Miss" and .2 or .65
	s.PlaybackSpeed=(name=="Miss" and 1.8 or name=="Block" and 1.25 or .91)+math.random()*.07
	s.Parent=r
	s:Play()
	game.Debris:AddItem(s,1.2)
end
remote.OnClientEvent:Connect(function(action,c,a,b)
	if not c or not c.Parent then return end
	if action=="Swing" then
		if c~=p.Character then pose.swing(c,a,b)
		elseif combo~=a then combo=a pose.swing(c,a,b) untilTime=b+cfg.Chain[a].Recovery end
	elseif action=="Impact" then
		pose.hit(c,a,b)
		audio(c,b and "Block" or "Hit")
	elseif action=="Miss" then audio(c,"Miss")
	elseif action=="Denied" and c==p.Character then
		queued=false untilTime=0 pose.cancel(c)
	end
end)
p.CharacterRemoving:Connect(function()
	untilTime,combo,queued,hold,guard,menu=0,0,false,nil,false,false
	gui.Enabled=false
end)
game.RunService.PreRender:Connect(function()
	local c=p.Character
	local h=c and c:FindFirstChildOfClass("Humanoid")
	if not h then return end
	local blocked=input.IsInventoryOpen() or input.IsWardrobeOpen() or input.ReviewOpen()
	if menu~=blocked then
		menu=blocked
		remote:FireServer(menu and "Menu" or "Resume",c)
	end
	local now=clock()
	local ok=available(c,h)
	local _,sprint=input.GetGait()
	if not ok or (sprint and now>=untilTime) then
		hold=nil queued=false
		pose.cancel(c)
		untilTime=0
	end
	if queued and now>=untilTime then queued=false punch() end
	local active=now<untilTime
	setGuard(c,h,hold~=nil and not active and not h:GetAttribute("SMExhausted"))
	local ready=ok and (active or guard or (untilTime>0 and not sprint and now<untilTime+cfg.Ready))
	local speed=ready and (active and cfg.StrikeSpeed or guard and cfg.GuardSpeed or cfg.Walk) or nil
	if h:GetAttribute("SMFightSpeed")~=speed then h:SetAttribute("SMFightSpeed",speed) end
	if h:GetAttribute("SMPunching")~=active then h:SetAttribute("SMPunching",active) end
	gui.Enabled=input.IsTouch() and ok==true and not h:GetAttribute("SMExhausted")
	shield.BackgroundColor3=guard and theme.Active or theme.Button
end)

if game.RunService:IsStudio() then
	user.InputBegan:Connect(function(i,processed)
		if not processed and i.KeyCode==Enum.KeyCode.B and input.CanLook() and rs:FindFirstChild("SMBoxingLab") then
			rs.SMBoxingLab:FireServer()
		end
	end)
end
