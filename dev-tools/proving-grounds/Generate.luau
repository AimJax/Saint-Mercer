-- Paste the complete file into the Studio Edit Mode Command Bar.
local RunService = game:GetService("RunService")
local localCopy = game.GameId == 0 and game.PlaceId == 0
assert(RunService:IsStudio() and RunService:IsEdit() and (localCopy or game.GameId == 10785508270),
	"Open the local QA copy or the designated Proving Grounds universe in Edit Mode.")
local ROOT, OWNER = "SaintMercerTestMap", "SaintMercer.ProvingGrounds.v1"
local origin = Vector3.new(0, 96, 0) -- Multiples of four keep water on the voxel grid.
local V, M = Vector3.new, Enum.Material
local stone = Color3.fromRGB(116, 125, 130)
local dark = Color3.fromRGB(47, 59, 65)
local paint = Color3.fromRGB(255, 188, 66)
local white = Color3.fromRGB(224, 233, 232)
local old = workspace:FindFirstChild(ROOT)
assert(localCopy or old, "Generate the initial map in a local copy")
local rebuild = localCopy and old and old:GetAttribute("RebuildGeometryOnce") == true
if old then
	assert(old:GetAttribute("Generator") == OWNER, "Map ownership mismatch")
end
if rebuild then
	assert(old:GetAttribute("Origin") == origin, "Map origin mismatch")
	for _, child in old:GetDescendants() do
		assert(child:GetAttribute("Generator") == OWNER, "Preserve added object before rebuilding: " .. child:GetFullName())
	end
end

local function make(class, name, parent)
	local item = Instance.new(class)
	item.Name = name
	item:SetAttribute("Generator", OWNER)
	item.Parent = parent
	return item
end
-- Both fresh generation and in-place updates install this same runtime.
local function installRuntime(target)
	local previous = target:FindFirstChild("StudioUtilities")
	if previous then
		assert(previous:IsA("Script") and previous:GetAttribute("Generator") == OWNER, "Unowned QA runtime")
		for _, item in previous:GetDescendants() do
			assert(item:GetAttribute("Generator") == OWNER, "Preserve custom runtime child: " .. item:GetFullName())
		end
	end
	local pad = target.CentralHub["QA Spawn"]
	assert(pad:IsA("SpawnLocation") and pad:GetAttribute("Generator") == OWNER, "Missing generated hub spawn")
	local server = make("Script", "StudioUtilities")
	local access = make("ModuleScript", "TesterAccess", server)
	access.Source = [==[
local QA_UNIVERSE = 10785508270
local testers = {
	[4782403146] = true, -- AimJaxXx
	[7764728278] = true, -- AbsolutelyYes11
	[4079078796] = true, -- Ice_meng27
}

local function environmentEnabled(universe, studio)
	return universe == QA_UNIVERSE or (studio and universe == 0)
end

local function authorized(universe, studio, userId)
	return environmentEnabled(universe, studio) and (studio or testers[userId] == true)
end

return table.freeze({environmentEnabled = environmentEnabled, authorized = authorized})
]==]
	server.Source = [==[
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local access = require(script.TesterAccess)
local universe, studio = game.GameId, RunService:IsStudio()
if not access.environmentEnabled(universe, studio) then return end

local function authorized(player)
	return player.Parent == Players and access.authorized(universe, studio, player.UserId)
end

local root = script.Parent
local hub = root.CentralHub
local spawn = hub["QA Spawn"]
spawn.Enabled = true
-- Eliminate the original low spawn from the engine's first-spawn selection.
local original = workspace:FindFirstChild("SpawnLocation")
if original and original:IsA("SpawnLocation") and original.Position.Y < spawn.Position.Y then
	original.Enabled = false
end

local function move(player, position)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if hrp then
		character:PivotTo(CFrame.new(position))
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.AssemblyLinearVelocity = Vector3.zero
	end
end

local initialized = {}
local function setup(player)
	if initialized[player] or not authorized(player) then return end
	initialized[player] = true
	player.RespawnLocation = spawn
	local function placeAtHub(character)
		local hrp = character:WaitForChild("HumanoidRootPart", 15)
		if hrp and player.Character == character and authorized(player) then
			-- Preserve the engine's spread across the pad when several players respawn.
			local relative = spawn.CFrame:PointToObjectSpace(hrp.Position)
			if math.abs(relative.X) > spawn.Size.X/2 or math.abs(relative.Z) > spawn.Size.Z/2
				or relative.Y < 0 or relative.Y > 12 then
				move(player, hub:GetAttribute("Arrival"))
			end
		end
	end
	player.CharacterAdded:Connect(function(character) task.defer(placeAtHub, character) end)
	if player.Character then task.defer(placeAtHub, player.Character) end
	local gui = player:WaitForChild("PlayerGui", 30)
	if gui and authorized(player) and not gui:FindFirstChild("ProvingGroundsHUD") then
		script.ProvingGroundsHUD:Clone().Parent = gui
	end
end
Players.PlayerAdded:Connect(setup)
for _, player in Players:GetPlayers() do task.spawn(setup, player) end
local loadFolder=Instance.new("Folder")
loadFolder.Name="ActiveLoad"
loadFolder.Parent=root.Performance
local function loadBodies(n)
	loadFolder:ClearAllChildren()
	local center=root.Performance:GetAttribute("Center")
	for i=0,n-1 do
		local p=Instance.new("Part")
		p.Name="Stress body"
		p.Size=Vector3.new(3,3,3)
		p.Position=center+Vector3.new((i%8)*5-18,8+math.floor(i/32)*5,-74+(math.floor(i/8)%4)*6)
		p.Parent=loadFolder
	end
end
local last={}
Players.PlayerRemoving:Connect(function(player)
	last[player]=nil
	initialized[player]=nil
end)
for _,prompt in root:GetDescendants() do
	if not prompt:IsA("ProximityPrompt") then continue end
	prompt.Enabled = true
	prompt.Triggered:Connect(function(player)
		if not authorized(player) then return end
		local char=player.Character
		local hrp=char and char:FindFirstChild("HumanoidRootPart")
		local hum=char and char:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum or hum.Health<=0 or (hrp.Position-prompt.Parent.Position).Magnitude>12 then return end
		if os.clock()-(last[player] or -1)<0.5 then return end
		last[player]=os.clock()
		local action=prompt:GetAttribute("Action")
		if action=="Travel" then move(player,prompt:GetAttribute("Destination"))
		elseif action=="Heal" then hum.Health=hum.MaxHealth
		elseif action=="Respawn" then player:LoadCharacterAsync()
		elseif action=="Props" then
			for _,p in root.Interaction:GetChildren() do
				if p:GetAttribute("Rest") then
					p.CFrame=p:GetAttribute("Rest")
					p.AssemblyLinearVelocity=Vector3.zero
					p.AssemblyAngularVelocity=Vector3.zero
				end
			end
		elseif action=="Clear" then loadBodies(0)
		elseif action=="Stress16" then loadBodies(16)
		elseif action=="Stress64" then loadBodies(64) end
	end)
end
]==]
	local hud = make("ScreenGui", "ProvingGroundsHUD", server)
	hud.ResetOnSpawn = false
	hud.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	local client = make("LocalScript", "Diagnostics", hud)
	client.Source = [==[
local run = game:GetService("RunService")
local input = game:GetService("UserInputService")
local player=game:GetService("Players").LocalPlayer
local gui=script.Parent
local toggle=Instance.new("TextButton")
toggle.Name="DiagnosticsToggle"
local function updateHint()
	toggle.Text = input.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and "Diagnostics  [J]" or "QA diagnostics"
end
updateHint()
input:GetPropertyChangedSignal("PreferredInput"):Connect(updateHint)
toggle.Size=UDim2.fromOffset(148,48)
toggle.Position=UDim2.fromOffset(8,8)
toggle.BackgroundColor3=Color3.fromRGB(40,50,55)
toggle.TextColor3=Color3.new(1,1,1)
toggle.Parent=gui
local label=Instance.new("TextLabel")
label.Name="Readout"
label.Size=UDim2.new(1,-16,0,164)
local limit=Instance.new("UISizeConstraint")
limit.MaxSize=Vector2.new(320,164)
limit.Parent=label
label.Position=UDim2.fromOffset(8,60)
label.BackgroundColor3=toggle.BackgroundColor3
label.TextColor3=toggle.TextColor3
label.TextWrapped=true
label.Visible=false
label.Parent=gui
local connection
local function toggleDiagnostics()
	label.Visible=not label.Visible
	if connection then connection:Disconnect() connection=nil end
	if not label.Visible then return end
	local elapsed,frames=0,0
	connection=run.PreRender:Connect(function(dt)
		elapsed+=dt
		frames+=1
		if elapsed<0.25 then return end
		local char=player.Character
		local hrp=char and char:FindFirstChild("HumanoidRootPart")
		local hum=char and char:FindFirstChildOfClass("Humanoid")
		if hum and hrp then
			local pos,vel=hrp.Position,hrp.AssemblyLinearVelocity
			local attrs={}
			for _,instance in {player,char,hum} do
				for k,v in instance:GetAttributes() do table.insert(attrs,k.."="..tostring(v)) end
			end
			table.sort(attrs)
			label.Text=string.format("XYZ  %.1f   %.1f   %.1f\nSpeed  %.1f st/s   |   %s\nFloor  %s\n%.0f FPS    %.1f ms\n%s",pos.X,pos.Y,pos.Z,Vector3.new(vel.X,0,vel.Z).Magnitude,hum:GetState().Name,hum.FloorMaterial.Name,frames/elapsed,elapsed*1000/frames,table.concat(attrs,"  "))
		end
		elapsed,frames=0,0
	end)
end
toggle.Activated:Connect(toggleDiagnostics)
input.InputBegan:Connect(function(event, processed)
	if not processed and event.KeyCode == Enum.KeyCode.J and not input:GetFocusedTextBox() then
		toggleDiagnostics()
	end
end)
]==]
	pad.Enabled = false
	for _, item in target:GetDescendants() do
		if item:IsA("ProximityPrompt") and item:GetAttribute("Generator") == OWNER then
			item.ClickablePrompt = true
			item.Enabled = false -- Only the scoped runtime enables these in Play.
		end
	end
	server.Parent = target
	if previous then previous:Destroy() end
end

if old and not rebuild then
	installRuntime(old)
	print("Updated QA utilities in place. Run Verify.luau before saving.")
	return
end

local root = make("Model", ROOT)
root:SetAttribute("Origin", origin)
local zones, destinations, water = {}, {}, {}
local zone, offset
local function part(name, x,y,z, w,h,d, material, color, class)
	local p = make(class or "Part", name, zone)
	p.Anchored = true
	p.Size = V(w,h,d)
	p.Position = offset + V(x,y,z)
	p.Material = material or M.Concrete
	p.Color = color or stone
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end
local function decalBar(name,x,z,w,d,color)
	local p = part(name,x,0.035,z,w,0.07,d,M.SmoothPlastic,color or paint)
	p.CanCollide, p.CanTouch, p.CanQuery = false,false,false
	return p
end
local function sign(title,x,z,width,y,height)
	height = height or 3.5
	local p = part("Sign "..title,x,(y or 0)+height/2,z,width or 16,height,0.35,M.Metal,dark)
	for _,face in {Enum.NormalId.Front, Enum.NormalId.Back} do
		local gui = make("SurfaceGui","Legend",p)
		gui.Face = face
		gui.CanvasSize = Vector2.new((width or 16)*32,height*32)
		local label = make("TextLabel","Text",gui)
		label.Size = UDim2.fromScale(0.94,0.9)
		label.Position = UDim2.fromScale(0.03,0.05)
		label.BackgroundTransparency = 1
		label.TextColor3, label.TextScaled, label.TextWrapped = white,true,true
		label.Font, label.Text = Enum.Font.GothamBold,title
	end
	return p
end
local function station(title,action,x,z,y,target)
	local p=sign(title,x,z,12,y,3)
	local prompt=make("ProximityPrompt","Operate",p)
	prompt.ActionText, prompt.ObjectText = title,"Proving grounds"
	prompt.RequiresLineOfSight=false
	prompt.MaxActivationDistance=9
	prompt:SetAttribute("Action",action)
	prompt:SetAttribute("Target",target)
	return p
end
local function lamp(x,z,tint,y)
	y=y or 14
	part("Lamp column",x,y/2,z,0.6,y,0.6,M.Metal,dark)
	local head=part("Luminaire",x,y,z,4,0.4,2,M.Neon,tint or white)
	local light=make("PointLight","Area light",head)
	light.Range, light.Brightness, light.Color=32,2,tint or white
end
-- Centers are in studs. Each normal plot has a southern arrival apron.
local plots={
	{"CentralHub","Central Hub",0,0},{"Locomotion","Locomotion",0,-280},
	{"SurfaceLab","Surface & Footsteps",320,-280},{"Traversal","Vertical Movement",-320,-280},
	{"Falling","Falling & Impact",-320,0},{"CameraLab","Camera Lab",320,0},
	{"AppearanceStudio","Appearance Studio",0,280},{"Aquatic","Aquatics",320,280},
	{"Interaction","Interaction & Interiors",-320,280},{"Combat","Combat Fixtures",-640,0},
	{"Vehicles","Vehicle Proving Grounds",0,-760,800,640},{"Performance","Multiplayer & Performance",640,0},
	{"UrbanBlock","Urban Integration Block",640,280},
}
local function selectZone(key)
	zone=zones[key]
	offset=zone:GetAttribute("Center")
end
for _,spec in plots do
	local key,title,x,z,w,d=table.unpack(spec)
	w,d=w or 280,d or 240
	local model=make("Model",key,root)
	model:SetAttribute("Center",origin+V(x,0,z))
	zones[key]=model
	selectZone(key)
	if key~="Aquatic" and key~="SurfaceLab" then
		part("Foundation",0,-1,0,w,2,d)
	end
	destinations[key]=offset+V(0,4,d/2-12)
	model:SetAttribute("Arrival",destinations[key])
	sign(title,0,d/2-2,32,0,5)
	if key~="CentralHub" then station("Return to hub","Travel",16,d/2-8,0,"CentralHub") end
	lamp(-22,d/2-7)
end

selectZone("CentralHub")
-- Flush pedestrian decks bridge the 40-stud service gaps between adjacent plots.
for _,link in {
	{"West to impact",-160,0,40,14},{"East to cameras",160,0,40,14},
	{"Impact to combat",-480,0,40,14},{"Cameras to performance",480,0,40,14},
	{"North to tracks",36,-140,14,40},{"South to appearance",36,140,14,40},
	{"Impact to traversal",-280,-140,14,40},{"Cameras to surfaces",360,-140,14,40},
	{"Impact to interiors",-280,140,14,40},{"Cameras to pools",360,140,14,40},
	{"Performance to city",676,140,14,40},{"Tracks to vehicles",36,-420,14,40},
} do
	local name,x,z,w,d=table.unpack(link)
	part(name,x,-0.5,z,w,1,d,M.DiamondPlate)
end
local spawn=part("QA Spawn",0,0.25,92,14,0.5,14,M.Metal,dark,"SpawnLocation")
spawn.Neutral,spawn.Duration=true,0
local directory={}
for i=2,#plots do
	local spec=plots[i]
	table.insert(directory,spec[2])
	local n=i-2
	station(spec[2],"Travel",-60+(n%4)*40,-32+math.floor(n/4)*27,0,spec[1])
end
sign("SAINT MERCER  /  FACILITY DIRECTORY\n"..table.concat(directory,"   /   "),0,-52,84,0,12)
sign("↑  FACILITY TRANSFERS",0,62,30)
station("Restore health","Heal",-32,82)
station("Reset character","Respawn",32,82)
sign("Future diagnostics",85,32,22)
decalBar("Utility bay",85,48,32,1)
for _,p in {{-72,-48},{72,-48},{-72,66},{72,66}} do lamp(p[1],p[2]) end

local function segment(name,x1,z1,x2,z2,width,y,thickness,material,color)
	local a,b=offset+V(x1,y,z1),offset+V(x2,y,z2)
	local p=part(name,0,0,0,width,thickness,(b-a).Magnitude,material,color)
	p.CFrame=CFrame.lookAt((a+b)/2,b)
	return p
end
local function path(name,points,width,material,color,y)
	for i=2,#points do
		local a,b=points[i-1],points[i]
		segment(name,a[1],a[2],b[1],b[2],width,y or 0.09,0.16,material,color)
	end
end
local function loop(name,x,z,rx,rz,eight,width,material,color)
	local points={}
	for i=0,48 do
		local a=i*math.pi/24
		table.insert(points,{x+rx*math.sin(a),z+rz*math.sin(a*(eight and 2 or 1)+(eight and 0 or math.pi/2))})
	end
	path(name,points,width,material,color)
end
selectZone("Locomotion")
for i,len in {25,50,100,200} do
	local z=-105+i*11
	part(len.." stud track",-110+len/2,0.1,z,len,0.2,8,M.Asphalt,dark)
	sign(len.." studs",-120,z,14)
	for distance=0,len,5 do
		local p=part(distance.." stud tick",-110+distance,0.22,z+2.8,0.2,0.04,2,M.SmoothPlastic,white)
		p.CanCollide=false
	end
end
sign("Acceleration  /  0–25",-96,-52,23)
sign("Braking  /  175–200",77,-52,23)
loop("Circular track",-85,0,32,32,false,5,M.Asphalt,dark)
loop("Figure eight",0,0,35,30,true,5,M.Asphalt,dark)
path("Zigzag",{{53,-32},{83,-15},{53,0},{83,16},{53,34}},5,M.Asphalt,dark)
path("Right angle and hairpin",{{-124,50},{-67,50},{-67,65},{-120,65}},5,M.Asphalt,dark)
for _,x in {88,93,101,114} do part("Collision corridor",x,4,0,1,8,76) end
sign("Free movement & stopping",0,75,30)

local function poolVolume(x,y,z,w,h,d)
	table.insert(water,{offset+V(x,y,z),V(w,h,d)})
end
selectZone("SurfaceLab")
-- Dry deck ends at x=104; water trough occupies [104,116], z=[-88,72].
part("Lane foundation",-18,-1,0,244,2,240)
part("Right bank",128,-1,0,24,2,240)
part("North bank",110,-1,-104,12,2,32)
part("Arrival apron",110,-1,96,12,2,48)
local mats={"Concrete","Asphalt","Pavement","Brick","Grass","Ground","Mud","Pebble","Sand","Wood","WoodPlanks","Metal","DiamondPlate","Fabric","Marble","Slate","Ice","Snow"}
for i,name in mats do
	local x=-131+(i-1)*12
	local lane=part(name.." lane",x,0.15,-8,11.8,0.3,160,M[name])
	lane.Color=({Color3.fromRGB(128,143,96),Color3.fromRGB(164,142,110),stone})[(i-1)%3+1]
	lane:SetAttribute("SurfaceId",name=="Pebble" and "Gravel" or name)
	sign(name=="Pebble" and "Gravel / Pebble" or name,x,76,11)
end
for i,name in mats do part("Transition "..name,88,0.15,-93+10*i,12,0.3,10,M[name]) end
sign("Mixed path",88,92,14)
poolVolume(110,-2,-8,12,4,160)
part("Wading bed",110,-2.5,-8,12,1,160)
sign("Shallow water",110,78,15)

local function ramp(name,x,z,w,run,degrees,base,material)
	local angle=math.rad(degrees)
	local rise=run*math.tan(angle)
	local p=part(name,x,(base or 0)+rise/2-math.cos(angle)/2,z,w,1,run/math.cos(angle),material)
	p.CFrame=CFrame.new(p.Position+V(0,0,math.sin(angle)/2))*CFrame.Angles(-angle,0,0)
	return rise
end
local function stairs(name,x,z,w,count,rise,tread,base)
	for i=1,count do
		local h=i*rise
		part(name.." "..i,x,(base or 0)+h/2,z+(i-0.5)*tread,w,h,tread)
	end
end
selectZone("Traversal")
for i=1,24 do
	local h=i/2
	local x=-129+((i-1)%12)*14
	local z=-101+math.floor((i-1)/12)*32
	part("Step "..h,x,h/2,z,11,h,12)
	sign(h.." st",x,z-9,9,0,2.5)
end
for i,angle in {5,10,15,25,35,45} do
	local x=-124+i*23
	ramp(angle.." degree slope",x,-20,14,32,angle)
	sign(angle.."°",x,-39,12)
end
for i,rise in {0.5,1,1.5} do
	local x=-121+(i-1)*30
	stairs("Stair "..rise,x,22,i*4,10,rise,2)
	sign(rise.." rise / "..(i*4).." wide",x,16,20)
end
local x=4
for _,gap in {2,4,6,8} do
	part("Gap launch",x,2,52,10,4,14)
	sign(gap.." stud gap →",x,41,11)
	x+=10+gap
end
part("Gap finish",x,2,52,10,4,14)
for i,data in {{"Low fence",2},{"Barrier",3.5},{"Railing",4}} do
	part(data[1],-115+i*24,data[2]/2,76,18,data[2],1,M.Metal)
end
for i=1,3 do
	local h=6*i
	local cx=66+(i-1)*24
	part("Roof "..i,cx,h-0.5,-37,21,1,32)
	part("Climb wall",cx,h/2,-44,16,h,2)
	part("Climbing truss",cx,h/2,-42,2,h,2,M.Metal,dark,"TrussPart")
	sign(h.." stud rooftop",cx,-56,21)
end
part("Overhanging ledge",88,9,1,20,1,12)
part("Ledge ladder",84,4.5,7,2,9,2,M.Metal,dark,"TrussPart")

selectZone("Falling")
for i,h in {5,10,15,25,50,75,100} do
	local x=-108+(i-1)*35
	part("Tower column "..h,x,h/2,-65,5,h,5,M.Metal,dark)
	part("Drop deck "..h,x,h-0.5,-60,24,1,16)
	sign(h.." stud drop",x,-67,16,h)
	local key="Drop"..h
	destinations[key]=offset+V(x,h+4,-59)
	station("Lift to "..h,"Travel",x,-26,0,key)
	station("Return to hub","Travel",x+9,-65,h,"CentralHub")
end
ramp("Sloped impact",62,-44,22,12,22)
stairs("Stepped impact",99,-50,18,5,1,3)
part("Contact obstacle",30,3,-47,5,6,5)
station("Reset character","Respawn",-30,68)
sign("Flat landing apron",0,18,28)

selectZone("CameraLab")
local function wall(name,x,z,w,d,h,base)
	return part(name,x,(base or 0)+h/2,z,w,h,d)
end
wall("Hall west",-90,-30,1,100,12)
wall("Hall east",-82,-36,1,88,12)
wall("Corner return",-62,8,41,1,12)
wall("Corner outer",-65,20,51,1,12)
part("Low ceiling",-86,7,-32,9,0.5,50)
for i=1,3 do
	local x=-33+i*24
	wall("Room divider",x,-68,1,32,12)
	wall("Doorway left",x+5,-52,10,1,12)
	wall("Doorway right",x+21,-52,6,1,12)
	part("Door lintel",x+14,10,-52,8,4,1)
	part("Room ceiling",x+12,12,-68,24,1,32)
	wall("Back wall",x+12,-84,24,1,12)
end
for i=1,16 do wall("Pillar",20+(i%4)*7,-10+math.floor((i-1)/4)*7,2,2,13) end
local glass=wall("Transparent wall",-24,35,28,0.4,12)
glass.Material,glass.Transparency=M.Glass,0.6
local ghost=wall("Non-collidable grille",20,35,28,0.3,12)
ghost.CanCollide,ghost.Transparency=false,0.4
wall("Thin occluder",62,35,26,0.2,12)
stairs("Stairwell",92,-60,10,12,0.8,2)
wall("Stairwell enclosure",86,-48,1,28,15)
part("Stairwell overhang",92,16,-38,14,1,26)
sign("Open camera & wardrobe court",0,78,38)

selectZone("AppearanceStudio")
for i,data in {{"White",white},{"Grey",stone},{"Dark",dark}} do
	local x=(i-2)*66
	part(data[1].." backdrop",x,10,-54,56,20,1,M.SmoothPlastic,data[2])
	part("Comparison dais",x,0.25,-38,28,0.5,24,M.SmoothPlastic,data[2])
	for _,m in {{"Front",0,20},{"Side",22,0},{"Rear",0,-13}} do sign(m[1],x+m[2],-38+m[3],8,0,2) end
	for h=1,10 do part("Scale "..h,x-18,h-0.5,-52,2,1,1,M.Metal,h%2==0 and white or dark) end
	lamp(x-23,-19,i==1 and Color3.fromRGB(255,208,159) or i==3 and Color3.fromRGB(181,214,255) or white)
	sign(({"Warm","Neutral","Cool"})[i],x,-4,18)
end
sign("Wardrobe inspection floor",0,62,32)
wall("Studio rear",0,-82,220,1,26)
part("Studio roof",0,26,-34,220,1,96)
for _,x in {-106,106} do wall("Studio side",x,-34,1,96,26) end

selectZone("Aquatic")
-- Pool interior [-80,80] x [-80,64]. Surface at datum, physical bed slopes below it.
part("West deck",-110,-1,0,60,2,240)
part("East deck",110,-1,0,60,2,240)
part("North deck",0,-1,-100,160,2,40)
part("South deck",0,-1,92,160,2,56)
poolVolume(0,-12,-8,160,24,144)
part("Deep pool bed",0,-24.5,-8,160,1,144)
part("Wading shelf",0,-2.5,54,160,1,20)
ramp("Graduated entry",0,12,160,64,math.deg(math.atan(22/64)),-24)
for _,x in {-80,80} do wall("Pool shell",x,-8,1,144,24,-24) end
for _,z in {-80,64} do wall("Pool shell",0,z,160,1,24,-24) end
for _,x in {-8,8} do wall("Tunnel side",x,-49,1,38,12,-24) end
part("Tunnel roof",0,-12,-49,17,1,38)
part("High dive",57,6,-77,14,1,18)
part("Diving ladder",57,3,-87,2,6,2,M.Metal,dark,"TrussPart")
part("Pool exit ladder",-75,-11,-78,2,26,2,M.Metal,dark,"TrussPart")
sign("Wade → gradient → deep water",0,76,38)
sign("Steep entry  /  tunnel below",0,-88,36)


local function building(name,x,z,w,d,h)
	wall(name.." back",x,z-d/2,w,1,h)
	for _,side in {-1,1} do
		wall(name.." side",x+side*w/2,z,1,d,h)
		wall(name.." frontage",x+side*(w+8)/4,z+d/2,(w-8)/2,1,h)
	end
	part(name.." roof",x,h,z,w+1,1,d+1)
	sign(name,x,z+d/2+0.5,20,8,3)
end
local function tableTop(name,x,z,w,d,h)
	part(name.." top",x,h-0.25,z,w,0.5,d,M.WoodPlanks)
	for _,side in {-1,1} do part(name.." support",x+side*(w/2-0.7),h/2,z,0.7,h,d-0.5,M.Metal,dark) end
end
selectZone("Interaction")
for i,name in {"Apartment A","Apartment B","Office A","Office B","Shop","Warehouse","Garage"} do
	local x=-99+((i-1)%4)*64
	local z=-72+math.floor((i-1)/4)*85
	building(name,x,z,52,52,16)
	tableTop(i==5 and "Counter" or "Table",x-10,z,12,5,3)
	tableTop("Bench",x,z-14,10,3,2)
	part("Chair",x+6,1.4,z+2,2.5,0.5,2.5,M.Wood,dark,"Seat")
	part("Chair base",x+6,0.65,z+2,2,1.3,2)
	for shelf=1,3 do part("Shelf",x+18,shelf*3,z-8,4,0.4,16,M.WoodPlanks) end
end
stairs("Exterior roof stair",121,-98,8,16,1,2)
part("Roof access landing",116,15.75,-65,16,0.5,5)
for i=1,8 do
	local p=part("Packing crate "..i,-52+i*6,2,56,4,4,4,M.WoodPlanks)
	if i%2==0 then
		p:SetAttribute("Rest",p.CFrame)
		p:AddTag("SMProvingGroundsProp")
		p.Anchored=false
	end
end
station("Reset props","Props",-25,82)

selectZone("Combat")
sign("Melee & dummy positions",-76,14,32)
for i=0,3 do
	local a=i*math.pi/2
	decalBar("Dummy position",-77+20*math.cos(a),-28+20*math.sin(a),5,5)
end
for _,x in {-106,-48} do wall("Arena perimeter",x,-28,1,58,3) end
wall("Arena perimeter",-77,-57,58,1,3)
for i,dist in {25,50,100,150} do
	local x=-9+(i-1)*29
	part("Range lane "..dist,x,0.1,65-dist/2,18,0.2,dist,M.Asphalt,dark)
	wall("Target backstop",x,65-dist,18,2,10)
	sign(dist.." studs",x,72,17)
end
building("Indoor fixtures",-83,63,64,48,14)
wall("Low cover",-101,62,12,2,3)
wall("High cover",-75,51,12,2,6)
wall("Concrete barricade",111,-44,18,3,4)
wall("Pillar",113,12,4,4,12)
for _,x in {105,119} do wall("Window jamb",x,-17,8,1,10) end
part("Window sill",112,2,-17,8,4,1)
part("Window header",112,9,-17,8,2,1)
stairs("Observation stairs",111,23,8,8,1,2)
part("Elevated range position",111,7.5,45,16,1,12)
part("Future moving target rail",44,5,-100,80,0.6,1,M.Metal,dark)

selectZone("Vehicles")
local function road(name,x,z,w,d)
	return part(name,x,0.12,z,w,0.24,d,M.Asphalt,dark)
end
road("Straight arterial",0,-263,752,38)
for x=-360,360,24 do
	for _,z in {-270,-256} do part("Lane divider",x,0.26,z,12,0.04,0.5,M.SmoothPlastic,white) end
end
road("Drag strip",0,-204,752,26)
for _,x in {-352,0,290,350} do
	part("Timing line",x,0.26,-204,1,0.04,24,M.SmoothPlastic,white)
end
sign("Launch",-352,-183,20)
sign("Braking zone",320,-183,32)
loop("Skidpad",-254,-76,67,67,false,22,M.Asphalt,dark)
loop("Figure eight",-44,-68,103,64,true,22,M.Asphalt,dark)
road("Slalom lane",233,-75,245,28)
for i=1,10 do part("Slalom bollard",100+i*22,1.5,-75+(i%2)*8-4,2,3,2,M.Plastic,paint) end
for _,x in {-316,-228} do road("City street",x,150,24,240) end
for _,z in {94,185} do road("Cross street",-274,z,204,24) end
for _,x in {-331,-213} do part("Curb",x,0.35,134,2,0.7,57) end
road("Parking court",-148,224,75,35)
for i=1,7 do part("Parking bay",-184+i*9,0.26,224,0.4,0.04,19,M.SmoothPlastic,white) end
for _,x in {-304,-244} do part("Speed bump",x,0.52,94,3,1,22,M.Rubber,paint) end
ramp("Hill climb",-113,103,24,85,20)
ramp("Hill descent",-113,188,24,85,-20,85*math.tan(math.rad(20)))
local points={}
for i=0,18 do
	local angle=i*math.pi/18
	table.insert(points,{51+65*math.cos(angle),72+65*math.sin(angle)})
end
for i=2,#points do
	local a,b=points[i-1],points[i]
	local p=segment("Banked curve",a[1],a[2],b[1],b[2],24,3.5,1,M.Asphalt,dark)
	p.CFrame*=CFrame.Angles(0,0,math.rad(15))
end
for _,x in {-14,116} do ramp("Bank entry",x,57,24,30,math.deg(math.atan(3.5/30))) end
loop("Off-road dirt circuit",252,116,96,67,false,19,M.Ground,Color3.fromRGB(130,103,77))
for i=1,9 do
	local p=part("Uneven dirt",177+i*15,0.5,182,13,1+i%3,12,M.Ground)
	p.Orientation=V(i%3*3,0,(i%4-2)*3)
end
building("Workshop",180,247,62,50,22)
-- Wide drive-through garage bay beside the pedestrian workshop.
for _,x in {239,290} do wall("Garage bay side",x,248,2,58,20) end
part("Garage canopy",264,20,248,54,1,60)
road("Impact approach",37,235,124,20)
wall("Impact block",100,235,4,32,14)
sign("Controlled impact lane",20,251,35)

selectZone("Performance")
for i=1,12 do
	decalBar("Replication position",((i-1)%6)*13-32,math.floor((i-1)/6)*18+30,4,4)
end
wall("Stress pen rear",0,-88,92,2,14)
wall("Stress pen front",0,-30,92,2,14)
for _,x in {-46,46} do wall("Stress pen side",x,-59,2,58,14) end
station("16 bodies","Stress16",-25,-16)
station("64 bodies","Stress64",0,-16)
station("Clear load","Clear",25,-16)
sign("Replication grid  /  observers",0,66,38)
sign("Crowd staging",-91,12,28)
sign("Vehicle density bay",91,12,28)

selectZone("UrbanBlock")
road("Main street",0,3,278,32)
road("Side street",16,0,22,236)
for _,z in {-18,24} do part("Sidewalk",0,0.4,z,278,0.8,9,M.Pavement) end
for i=1,8 do part("Crosswalk stripe",37,0.28,-13+i*3.4,9,0.04,1.5,M.SmoothPlastic,white) end
for i,name in {"Corner market","Cafe","Apartments","Residences"} do
	local x=({-103,-49,59,110})[i]
	building(name,x,-59,40,43,16+i*2)
	part("Roof access truss",x+18,(16+i*2)/2,-36,2,16+i*2,2,M.Metal,dark,"TrussPart")
end
for _,x in {-114,-52,56,116} do lamp(x,24) end
part("Pocket park",-76,0.2,69,97,0.4,65,M.Grass,Color3.fromRGB(108,139,104))
tableTop("Park bench",-78,72,12,3,2)
for _,x in {-125,-27} do wall("Park fence",x,69,1,65,3) end
road("Public parking",84,69,92,60)
for i=1,8 do part("Parking stripe",40+i*10,0.26,76,0.4,0.04,22,M.SmoothPlastic,white) end
sign("Park entrance",-76,34,22)

installRuntime(root)
for _,item in root:GetDescendants() do
	if item:IsA("ProximityPrompt") and item:GetAttribute("Action")=="Travel" then
		item:SetAttribute("Destination",assert(destinations[item:GetAttribute("Target")]))
	end
end

-- A completed run owns only these two grid-aligned liquid volumes. Rebuilds
-- verify them and leave their contents in place. Bent/edited cells abort.
local terrain=workspace.Terrain
local regions={}
for _,spec in water do
	local pos,size=table.unpack(spec)
	local region=Region3.new(pos-size/2,pos+size/2)
	local channels=terrain:ReadVoxelChannels(region,4,{"SolidOccupancy","LiquidOccupancy"})
	for x,ys in channels.SolidOccupancy do
		for y,zs in ys do
			for z,solid in zs do
				assert(solid==0 and channels.LiquidOccupancy[x][y][z]==(old and 1 or 0),
					"Terrain differs from expected water footprint. Preserve or relocate it before building.")
			end
		end
	end
	table.insert(regions,region)
end
local wrote={}
local ok,err=pcall(function()
	if not old then
		for _,r in regions do
			terrain:FillRegion(r,4,M.Water)
			table.insert(wrote,r)
		end
	end
	root.Parent=workspace
end)
if not ok then
	for _,r in wrote do terrain:FillRegion(r,4,M.Air) end
	root:Destroy()
	error(err)
end
if old then old:Destroy() end
print("Saint Mercer proving grounds ready:",#plots,"facilities;",#root:GetDescendants(),"generated instances.")
