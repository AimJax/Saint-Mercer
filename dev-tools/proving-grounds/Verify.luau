-- Read-only Studio Edit Mode acceptance checks. Paste the complete file.
assert(game:GetService("RunService"):IsEdit(), "Run in Edit Mode")
local root = assert(workspace:FindFirstChild("SaintMercerTestMap"), "Generate the map first")
local owner = root:GetAttribute("Generator")
assert(owner == "SaintMercer.ProvingGrounds.v1")
local zones = {"CentralHub", "Locomotion", "SurfaceLab", "Traversal", "Falling",
	"CameraLab", "AppearanceStudio", "Aquatic", "Interaction", "Combat",
	"Vehicles", "Performance", "UrbanBlock"}
local plots = 0
for _, child in root:GetChildren() do
	if child:IsA("Model") then plots += 1 end
end
assert(plots == #zones)
local cast = RaycastParams.new()
cast.FilterType = Enum.RaycastFilterType.Include
cast.FilterDescendantsInstances = {root}
local function checkLanding(position)
	local hit = workspace:Raycast(position, Vector3.new(0,-8,0), cast)
	assert(hit and hit.Instance.CanCollide, "No landing under " .. tostring(position))
end
for _, name in zones do
	local zone = assert(root:FindFirstChild(name), name)
	checkLanding(zone:GetAttribute("Arrival"))
end
local links, props = 0, 0
for _, item in root:GetDescendants() do
	assert(item:GetAttribute("Generator") == owner, item:GetFullName())
	if item:IsA("ProximityPrompt") and item:GetAttribute("Action") == "Travel" then
		links += 1
		checkLanding(item:GetAttribute("Destination"))
	elseif item:IsA("BasePart") and not item.Anchored then
		assert(item:HasTag("SMProvingGroundsProp") and item:GetAttribute("Rest"))
		props += 1
	end
end
assert(links == 38 and props == 4)
assert(not root.CentralHub["QA Spawn"].Enabled)
assert(not root.Performance:FindFirstChild("ActiveLoad"))
local runtime = root.StudioUtilities
assert(runtime:IsA("Script") and runtime.Enabled)
local hud = runtime.ProvingGroundsHUD
assert(hud:IsA("ScreenGui") and not hud.ResetOnSpawn and hud.Diagnostics.Enabled)
-- Require a fresh clone so repeated Edit Mode checks cannot use an older cached policy.
local module = runtime.TesterAccess:Clone()
local access = require(module)
module:Destroy()
local qa, production = 10785508270, 10784711469
for _, id in {4782403146,7764728278,4079078796} do
	assert(access.authorized(qa, false, id), "QA tester rejected")
	for _, universe in {production, 1} do
		for _, studio in {true, false} do
			assert(not access.environmentEnabled(universe, studio) and not access.authorized(universe, studio, id))
		end
	end
	assert(not access.authorized(0, false, id))
end
assert(access.authorized(0, true, -1) and access.authorized(qa, true, -2))
assert(not access.authorized(qa, false, -1) and not access.authorized(qa, false, 1))
for _, item in root:GetDescendants() do
	if item:IsA("ProximityPrompt") then
		assert(item.ClickablePrompt and not item.Enabled and item.Style == Enum.ProximityPromptStyle.Default)
	end
end
for _, material in {"Concrete","Asphalt","Pavement","Brick","Grass","Ground","Mud",
	"Pebble","Sand","Wood","WoodPlanks","Metal","DiamondPlate","Fabric","Marble","Slate","Ice","Snow"} do
	local lane = root.SurfaceLab[material .. " lane"]
	assert(lane.Material == Enum.Material[material] and lane.Size.Z >= 100, material)
end
for _, height in {5,10,15,25,50,75,100} do
	local deck = root.Falling["Drop deck " .. height]
	assert(deck.Position.Y + deck.Size.Y/2 - root.Falling:GetAttribute("Center").Y == height)
end
for _, sample in {
	root.Aquatic:GetAttribute("Center") + Vector3.new(2,-10,-46),
	root.SurfaceLab:GetAttribute("Center") + Vector3.new(110,-2,-6),
} do
	local half = Vector3.new(2,2,2)
	local region = Region3.new(sample-half, sample+half)
	local cells = workspace.Terrain:ReadVoxelChannels(region,4,{"LiquidOccupancy"})
	assert(cells.LiquidOccupancy[1][1][1] == 1, "Missing water at " .. tostring(sample))
end
print(string.format("Verified %d facilities, %d travel prompts and %d resettable props.",plots,links,props))
