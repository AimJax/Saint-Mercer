-- Packed R15 channels. Each frame stores only weighted joints, in mask order.
local Encoding = game:GetService("EncodingService")
local Sampler = {}
local names = string.split("Root Waist Neck LeftShoulder LeftElbow LeftWrist RightShoulder RightElbow RightWrist LeftHip LeftKnee LeftAnkle RightHip RightKnee RightAnkle"," ")
function Sampler.rig(model)
	local joints = {}
	for _,v in model:GetDescendants() do
		if v:IsA("Motor6D") or v:IsA("AnimationConstraint") then
			local i = table.find(names,v.Name)
			if i then joints[i]=v end
		end
	end
	return joints
end

local function frame(b,o)
	local read = buffer.readi16
	return CFrame.new(read(b,o)/8192,read(b,o+2)/8192,read(b,o+4)/8192,
		read(b,o+6)/32767,read(b,o+8)/32767,read(b,o+10)/32767,read(b,o+12)/32767)
end

function Sampler.decode(encoded)
	local b = Encoding:DecompressBuffer(Encoding:Base64Decode(buffer.fromstring(encoded)),Enum.CompressionAlgorithm.Zstd)
	local count,mask = buffer.readu16(b,0),buffer.readu16(b,2)
	local times,frames = {},{}
	local o = 4+4*count
	for i=1,count do
		times[i] = buffer.readf32(b,4*i)
		local pose = {}
		for j=1,#names do
			if bit32.btest(mask,2^(j-1)) then
				pose[j]=frame(b,o)
				o+=14
			end
		end
		frames[i]=pose
	end
	assert(o==buffer.len(b) and times[count]>0)
	return {times=times,frames=frames,length=times[count]}
end

function Sampler.sample(clip,t,out,weight,keepArms)
	local times=clip.times
	local lo,hi=1,#times
	while hi-lo>1 do
		local mid=math.floor((lo+hi)/2)
		if times[mid]<=t then lo=mid else hi=mid end
	end
	local a=math.clamp((t-times[lo])/(times[hi]-times[lo]),0,1)
	for i,v in clip.frames[lo] do
		if not keepArms or i<4 or i>9 then
			local cf=v:Lerp(clip.frames[hi][i],a)
			out[i]=weight and out[i] and out[i]:Lerp(cf,weight) or cf
		end
	end
end
return Sampler
