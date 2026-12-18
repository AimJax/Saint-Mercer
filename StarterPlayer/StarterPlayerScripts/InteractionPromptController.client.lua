local p=game.Players.LocalPlayer
local UIS=game.UserInputService
local PPS=game.ProximityPromptService
local T=require(script.Parent.UITheme)
local Input=require(script.Parent.InputController)
local B=require(game.ReplicatedStorage:WaitForChild("MercerBindings"))
local gui=Instance.new("ScreenGui")
gui.Name="SMContext"
gui.ResetOnSpawn=false
gui.DisplayOrder=7
gui.Parent=p:WaitForChild("PlayerGui")
local prompt=T.round(Instance.new("TextButton"),12)
prompt.BackgroundColor3=T.Midnight
prompt.BackgroundTransparency=.09
prompt.AutoButtonColor=false
prompt.Text=""
prompt.Visible=false
prompt.AnchorPoint=Vector2.new(.5,1)
prompt.Size=UDim2.fromOffset(288,60)
prompt.Position=UDim2.new(.5,0,.69,0)
prompt.Parent=gui
local function label(x,y,w,h,size,color)
	local l=Instance.new("TextLabel")
	l.Size=UDim2.fromOffset(w,h) l.Position=UDim2.fromOffset(x,y)
	l.BackgroundTransparency=1 l.TextColor3=color l.TextSize=size l.Font=T.Bold l.Text=""
	l.TextXAlignment=Enum.TextXAlignment.Left l.TextTruncate=Enum.TextTruncate.AtEnd
	l.Parent=prompt
	return l
end
local key=T.round(label(10,10,40,40,17,T.Midnight),8)
key.BackgroundColor3=T.Text key.BackgroundTransparency=0 key.TextXAlignment=Enum.TextXAlignment.Center
local title=label(61,7,218,24,15,T.Text)
local hint=label(61,31,218,19,12,T.Muted)
local meter=T.round(Instance.new("Frame"),2)
meter.BackgroundColor3=Color3.new(1,1,1) meter.BorderSizePixel=0 meter.Position=UDim2.new(0,10,1,-4) meter.Parent=prompt
T.gradient(meter)
local seen={}
local current,alternate,press,began
local function cancel()
	press=nil began=nil meter.Visible=false
end
cancel()
PPS.PromptShown:Connect(function(o)
	if o:GetAttribute("SMItemPrompt") or o:GetAttribute("SMWorldAction") then seen[o]=true end
end)
PPS.PromptHidden:Connect(function(o) seen[o]=nil end)
local function eligible()
	local c=p.Character
	local h=c and c:FindFirstChildOfClass("Humanoid")
	return Input.CanLook() and h and h.Health>0 and not h.SeatPart and not h:GetAttribute("SMRagdolled")
		and not p:GetAttribute("SMWeaponTransition") and not p:GetAttribute("SMReloadEnd")
		and (h:GetAttribute("SMHardLandingUntil") or 0)<=os.clock() and c:FindFirstChild("HumanoidRootPart")
end
local params=RaycastParams.new()
params.RespectCanCollide=true
local function score(o,root,cam)
	local parent=o.Parent
	if not o.Enabled or not parent or not o:IsDescendantOf(workspace) then return end
	local a=parent:IsA("Attachment") and parent.WorldPosition or parent:GetPivot().Position
	local dist=(a-root.Position).Magnitude
	if dist>o.MaxActivationDistance then return end
	local _,visible=cam:WorldToViewportPoint(a)
	if not visible then return end
	local ray=a-cam.CFrame.Position
	if ray.Magnitude<.01 then return end
	params.FilterDescendantsInstances={p.Character,parent:IsA("Attachment") and parent.Parent or parent}
	if workspace:Raycast(cam.CFrame.Position,ray,params) then return end
	local focus=cam.CFrame.LookVector:Dot(ray.Unit)
	return focus*3-dist/o.MaxActivationDistance+(o:GetAttribute("SMItemPrompt") and .2 or 0)+((o==current or o==alternate) and .09 or 0)+(o:GetAttribute("SMInteractionPriority") or 0)
end
local function update()
	local root=eligible()
	local best,value,alt=nil,-math.huge,nil
	if root then
		for o in seen do
			if not o.Parent then seen[o]=nil continue end
			if o:GetAttribute("SMInspect") then continue end
			local n=score(o,root,workspace.CurrentCamera)
			if n and n>value then best,value=o,n end
		end
		if best then
			local open=best.Parent:FindFirstChild("InspectBag")
			if open and seen[open] and open.Enabled then alt,best=best,open end
		end
	end
	if current~=best then
		cancel()
		current=best
		prompt.Visible=best~=nil
		if best then
			prompt.Position=UDim2.new(.5,0,.69,6)
			T.animate(prompt,{Position=UDim2.new(.5,0,.69,0)},.13)
		end
	end
	alternate=alt
	if not best then return end
	local touch=Input.IsTouch()
	local long=began and alt and os.clock()-began>=B.AlternateHold
	key.Text=touch and "Tap" or B.label(B.Interact)
	local arsenal=alt and alt.ActionText=="Restock Arsenal"
	title.Text=arsenal and (long and "Release to restock" or best.ObjectText) or long and "Release to pick up" or alt and "Open "..best.ObjectText or best.ActionText
	hint.Text=arsenal and (touch and "Tap to open / Hold to Restock Arsenal" or "Open / Hold E to Restock Arsenal") or alt and (long and best.ObjectText or (touch and "Hold to pick up" or "Hold "..key.Text.." to pick up")) or (best.ObjectText~="" and best.ObjectText or "Interact")
	if began and alt then
		meter.Visible=true
		meter.Size=UDim2.new(0,268*math.min(1,(os.clock()-began)/B.AlternateHold),0,3)
	end
end
local function start()
	if current and not press and eligible() then press=current began=os.clock() end
end
local function finish()
	local old=press
	if not old then return end
	update()
	if press~=old or current~=old then cancel() return end
	local o=alternate and os.clock()-began>=B.AlternateHold and alternate or old
	cancel()
	if o and o.Parent and seen[o] and eligible() then
		o:InputHoldBegin()
		task.defer(function() if o.Parent then o:InputHoldEnd() end end)
		T.cue("done")
	end
end
UIS.InputBegan:Connect(function(i,used)
	if not used and i.KeyCode==B.Interact then start() end
end)
local pointer
prompt.InputBegan:Connect(function(i)
	if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then pointer=i start() end
end)
UIS.InputEnded:Connect(function(i)
	if i.KeyCode==B.Interact or i==pointer then pointer=nil finish() end
end)
UIS.WindowFocusReleased:Connect(cancel)
UIS.TextBoxFocused:Connect(cancel)
local elapsed=0
game.RunService.Heartbeat:Connect(function(dt)
	elapsed+=dt
	if not current and not next(seen) or elapsed<(press and .025 or .075) then return end
	elapsed=0 update()
end)
