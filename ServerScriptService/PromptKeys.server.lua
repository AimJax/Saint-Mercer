-- Use the shared contextual dispatcher for QA stations. Keep Triggered listeners authoritative.
local function assign(p)
	if not p:IsA("ProximityPrompt") or p:GetAttribute("SMItemPrompt") then return end
	if p.KeyboardKeyCode==Enum.KeyCode.E or p.KeyboardKeyCode==Enum.KeyCode.Q or p.KeyboardKeyCode==Enum.KeyCode.G then
		p:SetAttribute("SMWorldAction",true)
		p.KeyboardKeyCode=Enum.KeyCode.Unknown
		p.Exclusivity=Enum.ProximityPromptExclusivity.AlwaysShow
		p.Style=Enum.ProximityPromptStyle.Custom
	end
end
local map=workspace:WaitForChild("SaintMercerTestMap")
for _,p in map:GetDescendants() do assign(p) end
map.DescendantAdded:Connect(assign)
