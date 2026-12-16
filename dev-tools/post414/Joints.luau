-- Studio Play on R15 after ADS. Start, move, call _G.finishJoint() on the client.
local p=game.Players.LocalPlayer
local c=p.Character
local rig=require(game.ReplicatedStorage.MotionSampler).rig(c)
local joints={rig[4],rig[7],rig[3]}
local prev,angle={},{{},{},{}}
local con=game.RunService.RenderStepped:Connect(function()
 for i,j in joints do
  local now=j.Transform.Rotation
  if prev[i] then
   local _,a=prev[i]:ToObjectSpace(now):ToAxisAngle()
   table.insert(angle[i],math.deg(math.abs(a)))
  end
  prev[i]=now
 end
end)
function _G.finishJoint()
 con:Disconnect()
 local out={}
 for i,v in angle do
  table.sort(v)
  out[i]={#v,v[math.ceil(#v*.95)],v[#v]}
 end
 return game.HttpService:JSONEncode(out)
end
