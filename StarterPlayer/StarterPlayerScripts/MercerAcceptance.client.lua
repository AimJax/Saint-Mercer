-- Opt-in Studio test participants use real inventory, stance and result remotes.
if not game.RunService:IsStudio() then return end
local rs=game.ReplicatedStorage
local r=rs:WaitForChild("SMTestPair",12)
if not r then return end
local p=game.Players.LocalPlayer
local seq=0
local function init(i,opponent)
	local remote=rs.SMInventory
	local s=remote:InvokeServer("Get")
	local ids={}
	for _,item in s.Items do ids[item.DefinitionId]=item.Id end
	local function act(action,key,slot)
		task.wait(.24)
		s=remote:InvokeServer(action,{Id=ids[key],Slot=slot,Revision=s.Revision})
		assert(not s.Error,s.Error)
	end
	if i==1 then
		act("Equip","pistol_holster","Holster")
		act("StoreInHolster","pistol_9mm")
		act("Draw","pistol_9mm")
		game.RunService:BindToRenderStep("QA_Face",201,function()
			local cam=workspace.CurrentCamera
			local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			local target=opponent.Character and opponent.Character:FindFirstChild("HumanoidRootPart")
			if root and target then
				local pos=root.Position+Vector3.yAxis
				cam.CFrame=CFrame.lookAt(pos,target.Position+Vector3.yAxis)
			end
		end)
		require(script.Parent.WeaponState).TestAim=true
	else
		act("Equip","armor_carrier","Armor")
		act("Equip","backpack","Backpack")
		for _,item in s.Backpack.Items do ids[item.DefinitionId]=item.Id end
		act("InstallPlate","armor_plate")
		r:FireServer("armor",p:GetAttribute("SMArmorHUD"))
	end
end
rs:WaitForChild("SMCombatResult").OnClientEvent:Connect(function(o)
	r:FireServer("receipt",game.HttpService:JSONEncode({o.seq,o.status,o.region or "",o.damage,o.armor,o.broken,o.finish or ""}))
end)
r.OnClientEvent:Connect(function(action,b,role)
	if action=="init" then
		local ok,msg=pcall(init,b,role)
		r:FireServer("setup",ok and "ok" or tostring(msg))
	elseif action=="move" then
		game.RunService:UnbindFromRenderStep("QA_Strafe")
		if b~=0 then
			game.RunService:BindToRenderStep("QA_Strafe",1999,function()
				local h=p.Character.Humanoid
				h.WalkSpeed=4
				h:Move(Vector3.xAxis,false)
			end)
		end
	elseif action=="shot" then
		local id=p:GetAttribute("SMHeldId")
		if p:GetAttribute("SMWeaponState")~="Aiming" then r:FireServer("warning","not aiming") end
		seq+=1
		local t=b.Character
		r:FireServer("speed",string.format("%.1f vs %.1f",p.Character.HumanoidRootPart.AssemblyLinearVelocity.Magnitude,t.HumanoidRootPart.AssemblyLinearVelocity.Magnitude))
		if role=="Head" then
			r:FireServer("prone",string.format("%s state=%s floor=%s prone=%s",tostring(t.Head.Position),
				t.Humanoid:GetState().Name,t.Humanoid.FloorMaterial.Name,tostring(t.Humanoid:GetAttribute("SMProne"))))
		end
		rs.SMWeaponFire:FireServer(id,t[role].Position,seq,workspace:GetServerTimeNow())
	elseif action=="Prone" or action=="Crouch" then
		rs.SMCrouchRequest:FireServer(p.Character,action)
	end
end)
if not p.Character then p.CharacterAdded:Wait() end
p.Character:WaitForChild("HumanoidRootPart")
r:FireServer("ready")
