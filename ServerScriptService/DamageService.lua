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

-- Fictional R15 PvP balance; independent of real-world injury mechanics.
local regions={
	Head="Head",UpperTorso="UpperTorso",LowerTorso="LowerTorso",HumanoidRootPart="UpperTorso",
	LeftUpperArm="Arms",RightUpperArm="Arms",LeftLowerArm="Arms",RightLowerArm="Arms",LeftHand="Arms",RightHand="Arms",
	LeftUpperLeg="Legs",RightUpperLeg="Legs",LeftLowerLeg="Legs",RightLowerLeg="Legs",LeftFoot="Legs",RightFoot="Legs",
	Torso="UpperTorso",["Left Arm"]="Arms",["Right Arm"]="Arms",["Left Leg"]="Legs",["Right Leg"]="Legs",
}
local multipliers={Head=2.5,UpperTorso=1,LowerTorso=.85,Arms=.5,Legs=.65}
function DamageService.ResolveHit(part)
	if not part or not part:IsA("BasePart") then return nil end
	local node=part.Parent
	while node and node~=workspace do
		if node:IsA("Model") then
			local h=node:FindFirstChildOfClass("Humanoid")
			if h then
				local region=part.Parent==node and regions[part.Name] or nil
				-- Resolve cosmetic accessories through their actual body weld.
				if not region and part.Parent:IsA("Accessory") then
					for _,joint in ipairs(part:GetChildren()) do
						if joint:IsA("JointInstance") or joint:IsA("WeldConstraint") then
							local body=joint.Part0==part and joint.Part1 or joint.Part1==part and joint.Part0 or nil
							if body and body.Parent==node then region=regions[body.Name];if region then break end end
						end
					end
				end
				return h,region or "UpperTorso"
			end
		end
		node=node.Parent
	end
	return nil
end
function DamageService.ApplyFirearm(humanoid,base,region)
	local dealt=DamageService.Apply(humanoid,base*(multipliers[region] or 1),"Firearm")
	if dealt>0 then
		humanoid:SetAttribute("SMLastHitRegion",region or "UpperTorso")
		humanoid:SetAttribute("SMLastFirearmDamage",dealt)
		humanoid:SetAttribute("SMHitSerial",(humanoid:GetAttribute("SMHitSerial") or 0)+1)
	end
	return dealt
end

return DamageService
