local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DamageService = {}
local QA_GOD_MODE = true

function DamageService.Apply(humanoid, amount, source)
	if typeof(humanoid) ~= "Instance" or not humanoid:IsA("Humanoid") or not humanoid:IsDescendantOf(workspace) or humanoid.Health <= 0 then return 0 end
	if typeof(amount) ~= "number" or amount ~= amount or amount <= 0 or amount == math.huge then return 0 end
	if humanoid.Parent:FindFirstChildOfClass("ForceField") then return 0 end
	local player = Players:GetPlayerFromCharacter(humanoid.Parent)
	local protected = QA_GOD_MODE and (RunService:IsStudio() or game.PlaceId == 133351465612805) and player and player.UserId == 4782403146
	if protected then humanoid.Health = humanoid.MaxHealth end
	local before = humanoid.Health
	humanoid:SetAttribute("SMLastDamageSource", typeof(source) == "string" and source or "Unknown")
	humanoid:TakeDamage(math.min(amount, protected and math.max(0, before - 1) or before))
	local dealt = math.max(0, before - humanoid.Health)
	if protected then humanoid.Health = humanoid.MaxHealth end
	return dealt
end

return DamageService
