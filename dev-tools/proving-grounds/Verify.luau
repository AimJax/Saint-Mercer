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
local spawn = root.CentralHub["QA Spawn"]
assert(spawn.Enabled and spawn.Neutral, "Enable the neutral hub spawn in Edit Mode")
for _, item in workspace:GetDescendants() do
	if item:IsA("SpawnLocation") and item ~= spawn then
		assert(not item.Enabled, "Competing spawn: " .. item:GetFullName())
	end
end
assert(not root.Performance:FindFirstChild("ActiveLoad"))
local runtime = root.StudioUtilities
assert(runtime:IsA("Script") and runtime.Enabled)
local hud = runtime.ProvingGroundsHUD
assert(hud:IsA("ScreenGui") and not hud.ResetOnSpawn and hud.Diagnostics.Enabled)
assert(runtime.CrowdLab:IsA("ModuleScript") and hud.CrowdDiagnostics:IsA("ModuleScript"))
assert(game.StarterPlayer.DevTouchMovementMode == Enum.DevTouchMovementMode.Thumbstick, "Expected native fixed thumbstick")
local controls = root.Performance.CrowdControls
for _, n in {0,10,25,50,75,100} do
	local prompt = controls["Sign "..n.." NPCs"].Operate
	assert(prompt:GetAttribute("Action") == "Population" and prompt:GetAttribute("Setting") == n)
end
for _, mode in {"Idle","Active","Mixed"} do
	local prompt = controls["Sign "..mode].Operate
	assert(prompt:GetAttribute("Action") == "Mode" and prompt:GetAttribute("Setting") == mode)
end
for label, action in {["Pose on/off"]="Pose", ["Audio on/off"]="Audio", ["NPC collisions"]="Collisions", ["Start 30s run"]="Benchmark"} do
	assert(controls["Sign "..label].Operate:GetAttribute("Action") == action)
end
assert(controls["Sign Start 10m run"].Operate:GetAttribute("Setting") == 600)
for _, material in {Enum.Material.Concrete, Enum.Material.Grass, Enum.Material.WoodPlanks, Enum.Material.Pebble} do
	assert(controls["Crowd lane "..material.Name].Material == material)
end
assert(#controls:GetChildren() == 18)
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
