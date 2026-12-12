local Stamina = {}
local value = 100
local exhausted = false
local published = -1
local publishedExhausted

function Stamina.Reset()
	value = 100
	exhausted = false
	published = -1
	publishedExhausted = nil
end

function Stamina.CanSprint()
	return not exhausted and value > 0
end

function Stamina.TryJump()
	if exhausted or value < 8 then return false end
	value -= 8
	if value <= 0 then exhausted = true end
	return true
end

function Stamina.Step(humanoid, state, target, dt)
	dt = math.clamp(dt, 0, 0.1)
	if state == "Grounded" or state == "Wardrobe" or state == "Recovering" or state == "Seated" then
		if target >= 22 and state == "Grounded" then
			value = math.max(0, value - 4 * dt)
			if value <= 0 then exhausted = true end
		elseif target <= 7 then
			value = math.min(100, value + (target > 0 and 5 or 10) * dt)
		elseif exhausted then
			value = math.min(100, value + 5 * dt)
		end
	end
	if exhausted and value >= 25 then exhausted = false end
	local rounded = math.floor(value + 0.5)
	if rounded ~= published then
		published = rounded
		humanoid:SetAttribute("SMStamina", rounded)
	end
	if exhausted ~= publishedExhausted then
		publishedExhausted = exhausted
		humanoid:SetAttribute("SMExhausted", exhausted)
	end
end

return Stamina
