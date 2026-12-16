-- Studio Play server only, lab entrance
assert(game.RunService:IsStudio() and workspace:FindFirstChild("MercerTestDeck"))
local w=workspace:FindFirstChild("QAstop") or Instance.new("Part") w.Name="QAstop" w.Anchored=true w.Size=Vector3.new(30,12,1) w.Position=Vector3.new(-228,186,-517) w.Parent=workspace
