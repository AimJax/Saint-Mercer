local DamageService = {}

function DamageService.Apply(humanoid, amount, source)
	if typeof(humanoid) ~= "Instance" or not humanoid:IsA("Humanoid") or not humanoid:IsDescendantOf(workspace) or humanoid.Health <= 0 then return 0 end
	if typeof(amount) ~= "number" or amount ~= amount or amount <= 0 or amount == math.huge then return 0 end
	if humanoid.Parent:FindFirstChildOfClass("ForceField") then return 0 end
	local before = humanoid.Health
	humanoid:SetAttribute("SMLastDamageSource", typeof(source) == "string" and source or "Unknown")
	humanoid:TakeDamage(math.min(amount, before))
	return math.max(0, before - humanoid.Health)
end

return DamageService
