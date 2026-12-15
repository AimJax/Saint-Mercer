-- Studio Play, equipped sidearm and active ADS, disposable test lane.
assert(game.RunService:IsStudio())
local rs=game.ReplicatedStorage
local p=game.Players.LocalPlayer
local id=p:GetAttribute("SMHeldId")
assert(p:GetAttribute("SMWeaponState")=="Aiming")
local initial=p:GetAttribute("SMRounds")
local received={}
local conn=rs.SMCombatResult.OnClientEvent:Connect(function(o) table.insert(received,o.status) end)
local point=p.Character.HumanoidRootPart.Position+Vector3.new(0,0,-80)
local function fire(key,data,seq,age)
 rs.SMWeaponFire:FireServer(key,data,seq,workspace:GetServerTimeNow()-(age or 0))
 task.wait(.13)
end
fire("invalid",point,100)
fire(id,Vector3.new(0/0,0,0),101)
fire(id,{damage=100},102)
fire(id,point,103,5)
fire(id,point+Vector3.new(0,0,150),104)
fire(id,point,105)
fire(id,point,105)
task.wait(.3)
conn:Disconnect()
return {initial,p:GetAttribute("SMRounds"),table.concat(received,",")}
