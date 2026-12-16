local cam=workspace.CurrentCamera local p=game.Players.LocalPlayer local c=p.Character local r=c.HumanoidRootPart local tip=c.SMHeldItem:FindFirstChild("Muzzle",true)
local a={} local run=game.RunService
local function yaw(v) return math.deg(math.atan2(v.X,-v.Z)) end
local start=os.clock()
local conn=run.RenderStepped:Connect(function()
 local v=tip.WorldCFrame.LookVector local f=cam.CFrame.LookVector
 table.insert(a,string.format("%.3f %.1f %.1f %.1f %.1f %.1f",os.clock()-start,yaw(f),yaw(r.CFrame.LookVector),yaw(v),math.deg(math.asin(f.Y)),math.deg(math.asin(v.Y))))
end)
_G.sweep(3) task.wait(3.2) conn:Disconnect() return table.concat(a,"\n")
