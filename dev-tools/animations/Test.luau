local rs=game.ReplicatedStorage
local sam=require(rs.MotionSampler)
local rules=require(rs.MotionRules)
local data=table.clone(require(rs.MotionData))
data.JogV2=require(rs.JogV2).data
local n=0
local function check(actual,want)
	assert(actual==want, tostring(actual).." differs from "..tostring(want))
	n+=1
end
for _,stance in {"Stand","Crouch","Prone"} do
	for _,other in {"Stand","Crouch","Prone"} do
		local key=rules.change(stance,other)
		check(key~=nil,stance~=other and (stance=="Prone" or other=="Prone"))
		if key then assert(data[key]) end
	end
end
check(rules.lean(true,-1),"CrouchedLeanLeft")
check(rules.lean(false,1),"StandingLeanRight")
check(rules.lean(false,0),"")
check(rules.travel("Stand",true,-1,0,6),nil)
check(rules.travel("Stand",false,.707,-.707,7),"WalkForwardRight")
check(rules.travel("Stand",false,-.707,.707,7),"WalkBackwardLeft")
check(rules.travel("Crouch",true,-1,0,4),nil)
check(rules.travel("Stand",false,0,-1,14),"JogV2")
check(rules.travel("Stand",false,0,-1,22),nil)
check(rules.travel("Prone",true,0,0,0),"ProneIdle")
check(rules.travel("Prone",false,1,0,.47),"CrawlRight")
check(rules.travel("Prone",true,0,1,.47),"CrawlBackward")
check(rules.hit("Arms",true),"HitShoulderLeft")
check(rules.hit("Legs",false),"HitLegRight")
check(rules.hit("LowerTorso",false),"HitAbdomen")
local count=0
for k,v in data do
	local clip=sam.decode(v)
	for _,f in {0,.5,1} do
		local pose={}
		sam.sample(clip,clip.length*f,pose)
		assert(next(pose))
		for _,cf in pose do assert(cf.Position.Magnitude<6 and math.abs(cf.LookVector.Magnitude-1)<.001,k) end
	end
	count+=1
end
check(count,100)
local crawl=sam.decode(data.CrawlForward)
local arms=sam.decode(data.PronePistolAim)
local out={}
local elapsed={}
for tick=1,90 do
	local t=os.clock()
	for i=1,50 do
		sam.sample(crawl,(tick+i)/60%crawl.length,out)
		sam.sample(arms,(tick+i)/60%arms.length,out)
	end
	elapsed[tick]=1000*(os.clock()-t)
end
table.sort(elapsed)
return {checks=n,clips=count,medianMs=elapsed[45],p95Ms=elapsed[86]}
