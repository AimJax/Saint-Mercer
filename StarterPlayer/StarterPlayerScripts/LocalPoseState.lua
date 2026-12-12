local LocalPoseState = {}
local leanCharacter, headCharacter
local leanPitch, leanRoll, headYaw, headPitch = 0, 0, 0, 0

function LocalPoseState.SetLean(character, pitch, roll)
	leanCharacter = character
	leanPitch, leanRoll = pitch, roll
end

function LocalPoseState.SetHead(character, yaw, pitch)
	headCharacter = character
	headYaw, headPitch = yaw, pitch
end

function LocalPoseState.Get(character)
	return leanCharacter == character and leanPitch or 0,
		leanCharacter == character and leanRoll or 0,
		headCharacter == character and headYaw or 0,
		headCharacter == character and headPitch or 0
end

return LocalPoseState
