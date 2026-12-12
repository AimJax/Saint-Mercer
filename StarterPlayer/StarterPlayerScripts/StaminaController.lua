local Stamina = {}
local humanoid
local lastJump = -math.huge

function Stamina.Reset(h)
	humanoid = h
	lastJump = -math.huge
end

function Stamina.CanSprint()
	return humanoid ~= nil and humanoid:GetAttribute("SMExhausted") == false and (humanoid:GetAttribute("SMStamina") or 0) > 0
end

function Stamina.TryJump()
	if not Stamina.CanSprint() or (humanoid:GetAttribute("SMStamina") or 0) < 12 then return false end
	if os.clock() - lastJump < 0.65 then return false end
	lastJump = os.clock()
	return true
end

return Stamina
