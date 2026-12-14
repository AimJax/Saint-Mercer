-- The QA map uses default E prompts, including return-to-hub signs.
local map=workspace:FindFirstChild("SaintMercerTestMap")
if not map then return end
local function assign(v)
	if v:IsA("ProximityPrompt") and (v.KeyboardKeyCode==Enum.KeyCode.E or v.KeyboardKeyCode==Enum.KeyCode.Q) then
		v.KeyboardKeyCode=Enum.KeyCode.G
	end
end
for _,v in map:GetDescendants() do assign(v) end
map.DescendantAdded:Connect(assign)
