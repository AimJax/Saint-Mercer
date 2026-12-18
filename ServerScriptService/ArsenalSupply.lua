-- A fixed stock layout keeps restocks deterministic even with multiple viewers.
local Items=require(script.Parent.ItemService)
local Containers=require(script.Parent.ContainerService)
local Bags=require(script.Parent.BackpackService)
local profiles=require(game.ReplicatedStorage.WeaponDefinitions)
return function(drops,open)
	if game.PlaceId~=133351465612805 and not game:GetService("RunService"):IsStudio() then return end
	local crate=Items.Create("arsenal_crate")
	local storage=Bags.Get(crate.Id)
	local stock={}
	local function slot(id,x,y,n)
		table.insert(stock,{id=id,x=x,y=y,n=n or 1})
	end
	local mag=0
	for i,id in {"pistol_9mm","revolver_heavy","backup","duty","budget","premium","test_rifle","patrol","heavy","field","compact","salvage"} do
		if i<=6 then slot(id,1+2*((i-1)%4),i<=4 and 1 or 2)
		else slot(id,1+4*((i-7)%2),3+2*math.floor((i-7)/2)) end
		local m=profiles[id].Magazine
		if m then
			slot(m,1+mag%8,9+2*math.floor(mag/8))
			mag+=1
		end
	end
	slot("pistol_holster",4,11)
	slot("weapon_sling",5,11)
	for i,id in {"ammo_9","ammo_44","ammo_45","test_ammunition","ammo_308","ammo_shell"} do
		for y=13,15 do slot(id,i,y,120) end
	end
	local function refill()
		local layout=Containers.GetPositions(storage)
		local occupied={}
		for _,p in layout do occupied[p.X+8*p.Y]=true end
		for _,s in stock do
			if not occupied[s.x+8*s.y] then
				local v=assert(Items.Create(s.id,s.n))
				layout[v.Id]={X=s.x,Y=s.y,Rotated=false}
			end
		end
		assert(Containers.Replace(storage,layout))
	end
	refill()
	local box=Instance.new("Part")
	box.Name="Arsenal Supply Crate"
	box.Size=Vector3.new(6,2.5,3)
	box.Position=Vector3.new(-606,97.25,86)
	box.Anchored=true
	box.Color=Color3.fromRGB(54,70,62)
	box.Material=Enum.Material.Metal
	box.Parent=drops
	local function trim(size,x,y,z,color)
		local p=Instance.new("Part")
		p.Anchored=true
		p.Size=size
		p.Position=box.Position+Vector3.new(x,y,z)
		p.Color=color
		p.Material=Enum.Material.Metal
		p.CanCollide=false
		p.CanQuery=false
		p.Parent=box
	end
	local black=Color3.fromRGB(32,37,39)
	trim(Vector3.new(6.15,.22,3.14),0,1.2,0,black)
	for _,x in {-2.6,2.6} do
		trim(Vector3.new(.23,2.6,3.18),x,.06,0,black)
		trim(Vector3.new(.28,.28,3.21),x,1.22,0,Color3.fromRGB(241,164,66))
	end
	for _,face in {Enum.NormalId.Front,Enum.NormalId.Back} do
		local gui=Instance.new("SurfaceGui")
		gui.Face=face
		gui.CanvasSize=Vector2.new(600,250)
		gui.Parent=box
		local label=Instance.new("TextLabel")
		label.Size=UDim2.fromScale(.78,.62)
		label.Position=UDim2.fromScale(.11,.2)
		label.BackgroundTransparency=1
		label.TextColor3=Color3.fromRGB(247,225,171)
		label.Font=Enum.Font.GothamBold
		label.Text="ARSENAL\nSUPPLY CRATE"
		label.TextSize=52
		label.Parent=gui
	end
	local last=setmetatable({},{__mode="k"})
	for i,name in {"Open","Restock Arsenal"} do
		local prompt=Instance.new("ProximityPrompt")
		prompt.Name=i==1 and "InspectBag" or name
		prompt:SetAttribute("SMItemPrompt",true)
		if i==1 then prompt:SetAttribute("SMInspect",true) end
		prompt.Style=Enum.ProximityPromptStyle.Custom
		prompt.Exclusivity=Enum.ProximityPromptExclusivity.AlwaysShow
		prompt.ObjectText=box.Name
		prompt.ActionText=name
		-- Touch events have Unknown key codes and would trigger both prompts.
		prompt.KeyboardKeyCode=i==1 and Enum.KeyCode.F13 or Enum.KeyCode.F14
		prompt.GamepadKeyCode=i==1 and Enum.KeyCode.ButtonX or Enum.KeyCode.ButtonY
		prompt.UIOffset=Vector2.new(0,i==1 and -40 or 45)
		prompt.MaxActivationDistance=7
		prompt.RequiresLineOfSight=false
		prompt.HoldDuration=0
		prompt.Triggered:Connect(function(player)
			if os.clock()-(last[player] or -1)<.35 then return end
			if open(player,box,crate.Id,storage,i==2 and refill or nil) then last[player]=os.clock() end
		end)
		prompt.Parent=box
	end
	return crate.Id,storage,box
end
