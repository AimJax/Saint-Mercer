-- Absolute samples first, additive waist/neck, recoil and flinch last.
-- Remove in reverse order before the Animator writes the next pose.
local run=game:GetService("RunService")
local apply,undo={},{}
local Stack={}
local lastStep=-math.huge
function Stack.claimStep(now)
	if now-lastStep<.12 then return false end
	lastStep=now
	return true
end
function Stack.apply(order,callback) apply[order]=callback end
function Stack.undo(order,callback) undo[order]=callback end
run.PreAnimation:Connect(function(dt)
	for i=6,1,-1 do if undo[i] then undo[i](dt) end end
end)
run.PreSimulation:Connect(function(dt)
	for i=1,6 do if apply[i] then apply[i](dt) end end
end)
return Stack
