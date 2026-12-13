local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local gui=Players.LocalPlayer:WaitForChild("PlayerGui")
local label,connection
local fps=0
local elapsed,frames=0,0
local writing=false
local function decorate()
	if writing or not label or not label:IsDescendantOf(gui) then return end
	local original=label.Text:gsub("^FPS: %d+ | ","")
	if not original:match("^%s*XYZ") then return end
	local value=("FPS: %d | "):format(fps)..original
	if label.Text==value then return end
	writing=true
	label.Text=value
	writing=false
end
local function findPanel()
	if label and label:IsDescendantOf(gui) then return end
	if connection then connection:Disconnect();connection=nil end
	label=nil
	for _,v in ipairs(gui:GetDescendants()) do
		if v:IsA("TextLabel") and v.Text:match("^%s*XYZ") then
			label=v
			connection=v:GetPropertyChangedSignal("Text"):Connect(decorate)
			decorate()
			return
		end
	end
end
RunService.RenderStepped:Connect(function(dt)
	frames+=1;elapsed+=dt
	if elapsed<.5 then return end
	fps=math.floor(frames/elapsed+.5)
	frames=0;elapsed=0
	findPanel()
	decorate()
end)
