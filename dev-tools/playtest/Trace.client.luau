-- Disposable solo Studio Play command. Use "aim" before the directional pass,
-- "drop" immediately after releasing the platform, "setup" for a fresh inventory.
assert(game.RunService:IsStudio() and game.PlaceId==133351465612805)
local mode="aim"
if mode=="setup" then
assert(game.RunService:IsStudio())
local remote=game.ReplicatedStorage.SMInventory
local s=remote:InvokeServer("Get")
local ids={}
for _,i in s.Items do ids[i.DefinitionId]=i.Id end
local function act(action,key,slot)
 task.wait(.2)
 s=remote:InvokeServer(action,{Id=ids[key],Slot=slot,Revision=s.Revision})
 assert(not s.Error,s.Error)
end
act("Equip","pistol_holster","Holster")
act("StoreInHolster","pistol_9mm")
return s.Holster.Items[1].DefinitionId
elseif mode=="aim" then
local p=game.Players.LocalPlayer local c=p.Character local r=c.HumanoidRootPart local h=c.Humanoid
local a={}
local low,high,angle,prev,maxY=100,-100,0,nil,0
local n=0
local start=os.clock()
local conn
conn=game.RunService.PostSimulation:Connect(function(dt)
 if p:GetAttribute("SMWeaponState")=="Aiming" and h:GetAttribute("SMCrouched") then
 local cf=r.CFrame:ToObjectSpace(c.Head.CFrame)
 if prev then local _,d=prev:ToObjectSpace(cf):ToAxisAngle() angle=math.max(angle,math.deg(d)) maxY=math.max(maxY,math.abs(cf.Y-prev.Y)) end
 low=math.min(low,cf.Y) high=math.max(high,cf.Y) prev=cf n+=1
 if n%6==0 then table.insert(a,math.round(cf.Y*100)) end
 end
 if os.clock()-start>7 then conn:Disconnect() p:SetAttribute("QAtrace",game.HttpService:JSONEncode({low,high,angle,maxY,n,a})) end
end)
else
local c=game.Players.LocalPlayer.Character local h=c.Humanoid local r=c.HumanoidRootPart local j=c.LeftLowerLeg.LeftKnee
local a={} local count=0 local old="" local dips={} local y=r.Position.Y
local rag=false
for i=1,145 do
 game.RunService.PostSimulation:Wait()
 local role=h:GetAttribute("SMReviewRole") or ""
 if role~=old and role~="" then table.insert(a,role) end old=role
 if h:GetAttribute("SMRagdolled") then rag=true end
 if i%5==0 and role:find("Land") then table.insert(dips,math.round(math.deg(j.Transform:ToOrientation()))) end
end
return {y,r.Position.Y,a,dips,h.Health,rag,h:GetAttribute("SMServerFallDrop"),h:GetAttribute("SMLandingDrop")}
end
