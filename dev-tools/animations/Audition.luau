local rs=game.ReplicatedStorage
local sampler=require(rs.MotionSampler)
local data=require(rs.MotionData)
local panel=game.Players.LocalPlayer.PlayerGui.SMAnimationReview.Frame
local rig=panel.ViewportFrame.WorldModel:GetChildren()[1]
local joints=sampler.rig(rig)
local n,loads=0,0
local failed={}
local cpu=0
for _,row in require(rs.MotionIndex) do
	local ok,err=pcall(function()
		if row[5]~="" then
			local a=Instance.new("Animation")
			a.AnimationId="rbxassetid://"..row[5]
			local track=rig.Humanoid.Animator:LoadAnimation(a)
			track:Play(0)
			local start=os.clock()
			repeat task.wait() until track.Length>0 or os.clock()-start>3
			local loaded=track.Length>0
			track:Stop(0)
			track:Destroy()
			a:Destroy()
			assert(loaded)
			loads+=1
			return
		end
		local encoded=row[2]=="JogV2" and require(rs.JogV2).data or row[4]=="packed hook" and data[row[2]] or rs.SMReview:InvokeServer(row[1])
		local clip=sampler.decode(encoded)
		for _,fraction in {0,.5,.99} do
			game:GetService("RunService").PreSimulation:Wait()
			local t=os.clock()
			local pose={}
			sampler.sample(clip,clip.length*fraction,pose)
			for i,j in joints do j.Transform=pose[i] or CFrame.identity end
			cpu+=os.clock()-t
		end
		n+=1
	end)
	if not ok then failed[row[1]]=tostring(err) end
end
return {n,loads,failed,cpu}
