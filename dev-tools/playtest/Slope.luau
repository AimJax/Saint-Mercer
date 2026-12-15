local height=10
local slope=Instance.new("Part")
slope.Name="QA_slope"
slope.Size=Vector3.new(20,1,24)
slope.Anchored=true
slope.CFrame=CFrame.new(-228,97.74,-510)*CFrame.Angles(math.rad(7),0,0)
slope.Parent=workspace
assert(game.RunService:IsStudio() and game.PlaceId==133351465612805)
local p=game.Players:GetPlayers()[1]
local r=p.Character.HumanoidRootPart
local part=workspace:FindFirstChild("QA_drop") or Instance.new("Part")
part.Name="QA_drop"
part.Anchored=true
part.Size=Vector3.new(12,1,12)
part.Position=Vector3.new(-228,95.74+height+2,-510)
part.Parent=workspace
r.CFrame=CFrame.new(-228,99.35+height+2,-510)
r.AssemblyLinearVelocity=Vector3.zero
task.wait(.72)
task.delay(1.2,function() part:Destroy() end)
