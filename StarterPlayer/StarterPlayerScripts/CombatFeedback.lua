-- Only server receipts can drive the live indicator. Studio previews use a separate panel.
local Feedback={}
local styles={
	Hit={Color3.fromRGB(244,245,235),1.55,""},
	Armor={Color3.fromRGB(106,202,255),1.05,""},
	Break={Color3.fromRGB(121,222,255),.79,""},
	Head={Color3.fromRGB(255,195,97),2.05,""},
	Down={Color3.fromRGB(250,182,84),.92,"DOWN"},
	Elimination={Color3.fromRGB(250,100,88),1.31,"OUT"},
}
function Feedback.classify(out)
	if out.status~="Hit" or (out.damage<=0 and out.armor<=0) then return end
	return out.finish or (out.broken and "Break") or (out.armor>0 and "Armor") or (out.region=="Head" and "Head") or "Hit"
end
local function label(parent,pos)
	local t=Instance.new("TextLabel")
	t.AnchorPoint=Vector2.new(.5,.5)
	t.Size=UDim2.fromOffset(100,20)
	t.Position=pos
	t.Text=""
	t.BackgroundTransparency=1
	t.Font=Enum.Font.GothamMedium
	t.TextColor3=Color3.fromRGB(238,239,229)
	t.TextSize=12
	t.TextStrokeTransparency=.45
	t.Parent=parent
	return t
end
function Feedback.indicator(gui,pos)
	local group=Instance.new("CanvasGroup")
	group.AnchorPoint=Vector2.new(.5,.5)
	group.Position=pos
	group.Size=UDim2.fromOffset(116,96)
	group.BackgroundTransparency=1
	group.Visible=false
	group.Parent=gui
	local title=label(group,UDim2.new(.5,0,.5,29))
	local marks,shield={},{}
	local function line(x,y,len,angle,list)
		local t=Instance.new("Frame")
		t.AnchorPoint=Vector2.new(.5,.5)
		t.Size=UDim2.fromOffset(len,2)
		t.Position=UDim2.new(.5,x,.5,y)
		t.BorderSizePixel=0
		t.Rotation=angle
		t.Parent=group
		table.insert(list,t)
	end
	for _,x in {-1,1} do for _,y in {-1,1} do line(x*9,y*9,8,45*x*y,marks) end end
	for _,v in {{30,-8,14,0},{23,-2,12,90},{37,-2,12,90},{26,6,9,36},{34,6,9,-36},{30,-5,7,115},{30,0,5,34},{30,4,7,114}} do
		line(v[1],v[2],v[3],v[4],shield)
	end
	local tone=Instance.new("Sound")
	tone.Name="Confirmation"
	tone.SoundId="rbxasset://sounds/volume_slider.ogg"
	tone.Volume=.48
	tone.Parent=gui
	local click=Instance.new("Sound")
	click.SoundId="rbxasset://sounds/action_jump_land.mp3"
	click.Volume=.42
	click.Parent=gui
	local fade
	local serial=0
	return function(kind,broken)
		local s=styles[kind]
		if not s then return end
		serial+=1
		local token=serial
		if fade then fade:Cancel() end
		for _,t in marks do t.BackgroundColor3=s[1] t.Size=UDim2.fromOffset((kind=="Head" or kind=="Elimination") and 13 or 8,2) end
		for _,t in shield do t.BackgroundColor3=styles.Break[1] t.Visible=broken or kind=="Break" end
		group.Visible=true
		group.GroupTransparency=0
		title.Text=s[3]
		title.TextColor3=s[1]
		tone:Stop()
		click:Stop()
		tone.PlaybackSpeed=s[2]
		tone:Play()
		if kind=="Break" or kind=="Elimination" or kind=="Down" or broken then
			click.PlaybackSpeed=kind=="Break" and 2.1 or kind=="Down" and 1.4 or .95
			click:Play()
		end
		task.delay((kind=="Hit" or kind=="Armor") and .065 or .18,function()
			if serial~=token then return end
			fade=game.TweenService:Create(group,TweenInfo.new(.14),{GroupTransparency=1})
			fade:Play()
			fade.Completed:Once(function() if serial==token then group.Visible=false end end)
		end)
	end
end
function Feedback.mount(gui)
	local T=require(script.Parent.UITheme)
	local ui={ammo=label(gui,UDim2.new(1,-95,1,-39))}
	local a=ui.ammo
	a.Font=T.Bold a.TextSize=17 a.TextColor3=T.Text a.BackgroundColor3=T.Midnight
	a.Size=UDim2.fromOffset(144,40)
	T.round(a)
	a:GetPropertyChangedSignal("Text"):Connect(function() a.BackgroundTransparency=a.Text=="" and 1 or .15 end)
	local show=Feedback.indicator(gui,UDim2.fromScale(.5,.5))
	local last=0
	game.ReplicatedStorage:WaitForChild("SMCombatResult").OnClientEvent:Connect(function(out)
		if out.seq<=last then return end
		last=out.seq
		local kind=Feedback.classify(out)
		if not kind then return end
		if game.RunService:IsStudio() then
			gui:SetAttribute("Confirmation",kind)
			gui:SetAttribute("Serial",last)
		end
		show(kind,out.broken)
	end)
	return ui
end
return Feedback
