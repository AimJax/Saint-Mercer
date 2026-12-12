local SurfaceDetector = {}

local aliases = {
	Pebble = "Gravel",
}

local function surfaceName(material)
	return aliases[material.Name] or material.Name
end

function SurfaceDetector.Detect(character, footName, impact)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then return "Unknown" end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {character}
	params.RespectCanCollide = true
	params.IgnoreWater = true

	local foot = not impact and character:FindFirstChild(footName)
	local hit
	if foot and foot:IsA("BasePart") then
		local origin = foot.Position + Vector3.new(0, 0.5, 0)
		hit = workspace:Raycast(origin, Vector3.new(0, -(foot.Size.Y * 0.5 + 1.25), 0), params)
	end
	if not hit then
		local distance = humanoid.HipHeight + root.Size.Y * 0.5 + 1
		hit = workspace:Raycast(root.Position, Vector3.new(0, -distance, 0), params)
	end
	if hit then
		local override = hit.Instance:GetAttribute("SurfaceId")
		if type(override) == "string" and override ~= "" then
			return override, hit.Material, hit.Position, hit.Normal, hit.Instance
		end
		return surfaceName(hit.Material), hit.Material, hit.Position, hit.Normal, hit.Instance
	end
	local material = humanoid.FloorMaterial
	if material ~= Enum.Material.Air then
		return surfaceName(material), material
	end
	return "Unknown"
end

return SurfaceDetector
