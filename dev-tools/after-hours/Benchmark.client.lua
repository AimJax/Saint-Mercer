-- Run as a temporary PlayerGui LocalScript during Studio Play with the desktop inventory closed.
local g=game.Players.LocalPlayer.PlayerGui:WaitForChild("SMInventoryUI")
local v=g.World.Desktop.RotateCharacter.Character
local r=game.RunService.RenderStepped
local blur=game.Lighting.SMAfterHours
local out={}
local function mem() return math.round(game.Stats:GetTotalMemoryUsageMb()*10)/10 end
local function rate()
	local t=os.clock()
	for _=1,60 do r:Wait() end
	return math.round(60/(os.clock()-t))
end
out.closed=rate()
out.start=mem()
local function open()
	local start=os.clock()
	g:SetAttribute("RenderMs",nil)
	g.OpenDesktop:Fire()
	repeat r:Wait() until g:GetAttribute("RenderMs") or os.clock()-start>3
	assert(g:GetAttribute("RenderMs"),"open timeout")
	return math.round((os.clock()-start)*1000)
end
out.first=open()
out.blur=rate()
blur.Enabled=false
out.clear=rate()
blur.Enabled=true
out.layouts={}
for _,size in {{1280,720},{1920,1080},{2560,1440},{2560,1080}} do
	g.World.Size=UDim2.fromOffset(size[1],size[2])
	for _=1,5 do r:Wait() end
	local failed={}
	for _,o in g:GetDescendants() do
		if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Visible and not o.TextFits then table.insert(failed,o.Text) end
	end
	out.layouts[tostring(size[1]).."x"..size[2]]=failed
end
g.World.Size=UDim2.fromScale(1,1)
g.Enabled=false
task.wait(.35)
out.warm=mem()
out.cycles={}
for i=1,12 do
	local elapsed=open()
	local t=os.clock()
	g.Enabled=false
	repeat r:Wait() until not blur.Enabled or os.clock()-t>1
	table.insert(out.cycles,{elapsed,math.round(g:GetAttribute("RenderMs")*100)/100,math.round(v:GetAttribute("BuildMs")*100)/100,math.round((os.clock()-t)*1000),blur.Size})
end
task.wait(1)
out.finish=mem()
out.count=#g:GetDescendants()
g:SetAttribute("Benchmark",game.HttpService:JSONEncode(out))
