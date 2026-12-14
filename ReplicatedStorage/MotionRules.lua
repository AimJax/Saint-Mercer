local Rules={}
function Rules.lean(crouch,side)
	if side==0 then return "" end
	return (crouch and "Crouched" or "Standing").."Lean"..(side<0 and "Left" or "Right")
end
function Rules.change(from,to)
	if from==to then return end
	if to=="Prone" then return "ProneEnterFrom"..from end
	if from=="Prone" then return "ProneExitTo"..to end
	-- Stand and crouch share a continuous travel layer.
end
function Rules.travel(stance,aim,x,z,speed)
	local back=z>0
	local side=x<0 and "Left" or "Right"
	local lateral=math.abs(x)>math.abs(z)
	if stance=="Prone" then
		return speed<.07 and "ProneIdle" or "Crawl"..(lateral and side or back and "Backward" or "Forward")
	end
	if speed<.35 then return end
	if aim then
		if stance=="Stand" and math.abs(x)<.2 then return back and "AimBackward" or "AimForward" end
		return -- Animator owns the approved aim strafe blends
	end
	if stance=="Crouch" then return back and z>.4 and "CrouchBackward" or "CrouchWalk" end
	if speed>18 then return end
	if speed>10.5 then return "JogV2" end
	if math.abs(x)>.92 then return "Strafe"..side end
	if math.abs(x)>.38 then return (back and "WalkBackward" or "WalkForward")..side end
	if back then return "WalkBackward" end
end
function Rules.hit(region,left)
	local side=left and "Left" or "Right"
	if region=="Arms" then return "HitShoulder"..side end
	if region=="Legs" then return "HitLeg"..side end
	if region=="Head" then return "HitHead" end
	return region=="LowerTorso" and "HitAbdomen" or "HitChest"
end
return Rules
