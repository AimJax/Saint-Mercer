local CharacterState = {}

function CharacterState.Resolve(humanoid, wardrobeOpen, now)
	if not humanoid or humanoid.Health <= 0 then return "Dead" end
	local state = humanoid:GetState()
	if state == Enum.HumanoidStateType.Dead then return "Dead" end
	if humanoid:GetAttribute("SMRagdolled") == true or state == Enum.HumanoidStateType.Ragdoll or state == Enum.HumanoidStateType.FallingDown or state == Enum.HumanoidStateType.Physics or state == Enum.HumanoidStateType.PlatformStanding or state == Enum.HumanoidStateType.GettingUp then
		return "Incapacitated"
	end
	if humanoid.SeatPart or state == Enum.HumanoidStateType.Seated then return "Seated" end
	if wardrobeOpen then return "Wardrobe" end
	if (humanoid:GetAttribute("SMHardLandingUntil") or 0) > now then return "Recovering" end
	if state == Enum.HumanoidStateType.Swimming then return "Swimming" end
	if state == Enum.HumanoidStateType.Climbing then return "Climbing" end
	if state == Enum.HumanoidStateType.Jumping then return "Jumping" end
	if state == Enum.HumanoidStateType.Freefall or humanoid.FloorMaterial == Enum.Material.Air then return "Airborne" end
	return "Grounded"
end

function CharacterState.BlocksMovement(state)
	return state == "Dead" or state == "Incapacitated" or state == "Wardrobe" or state == "Recovering"
end

function CharacterState.CanJump(state, humanoid)
	local native = humanoid:GetState()
	return state == "Grounded" and humanoid.FloorMaterial ~= Enum.Material.Air and (native == Enum.HumanoidStateType.Running or native == Enum.HumanoidStateType.Landed)
end

function CharacterState.SuspendsAnimation(state)
	return state == "Dead" or state == "Incapacitated" or state == "Seated" or state == "Swimming"
end

function CharacterState.Publish(humanoid, state)
	if humanoid:GetAttribute("SMCharacterState") ~= state then
		humanoid:SetAttribute("SMCharacterState", state)
	end
end

return CharacterState
