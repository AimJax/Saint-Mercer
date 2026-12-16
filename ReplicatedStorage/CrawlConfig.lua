local Crawl={Speed=2.5, Period=1.12, Acceleration=11, Braking=15}

-- Sweep the extended body in both directions. Follow supported slopes
-- without mistaking the floor for a wall. Never shrink the root collider.
function Crawl.blocker(h,root,cf,params)
	local height=h.HipHeight+root.Size.Y*.5
	local down=Vector3.yAxis
	local floor=workspace:Raycast(cf.Position,-down*(height+.65),params)
	local up=floor and floor.Normal.Y>.78 and floor.Normal or down
	local base=cf.Position-down*height+up*.85
	if floor then base+=down*math.clamp(height-floor.Distance,-.12,.12) end
	local look=cf.LookVector
	local tangent=look-up*look:Dot(up)
	if tangent.Magnitude<.1 then return nil end
	local span=tangent.Unit*3
	return workspace:Spherecast(base,.6,span,params) or workspace:Spherecast(base,.6,-span,params)
end
return table.freeze(Crawl)
