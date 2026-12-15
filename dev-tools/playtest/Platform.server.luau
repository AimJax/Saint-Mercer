-- Disposable solo Studio Play server command. Set height for each trial.
local height=15
assert(game.RunService:IsStudio() and game.PlaceId==133351465612805)
local p=game.Players:GetPlayers()[1]
local r=p.Character.HumanoidRootPart
local part=workspace:FindFirstChild("QA_drop") or Instance.new("Part")
part.Name="QA_drop"
part.Anchored=true
part.Size=Vector3.new(12,1,12)
part.Position=Vector3.new(-228,95.74+height,-510)
part.Parent=workspace
r.CFrame=CFrame.new(-228,99.35+height,-510)
r.AssemblyLinearVelocity=Vector3.zero
task.wait(.72)
part:Destroy()
