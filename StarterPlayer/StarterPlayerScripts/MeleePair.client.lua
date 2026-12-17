if not game.RunService:IsStudio() then return end
local rs=game.ReplicatedStorage
local p=game.Players.LocalPlayer
local function attach(v)
	if v.Name~="SMBoxPair" then return end
	v.OnClientInvoke=function(act)
		local c=p.Character
		if act=="Face" or act=="Back" then
			game.RunService:UnbindFromRenderStep("FaceQA")
			game.RunService:BindToRenderStep("FaceQA",201,function()
				local cam=workspace.CurrentCamera
				cam.CFrame=CFrame.new(cam.CFrame.Position)*CFrame.Angles(0,act=="Face" and math.pi or 0,0)
			end)
		elseif act=="Invalid" then rs.SMMelee:FireServer("Punch",c,9999)
		elseif act=="Draw" then
			local a=rs.SMInventory:InvokeServer("Get")
			task.wait(.2)
			for _,i in a.Items do if i.DefinitionId=="pistol_9mm" then rs.SMInventory:InvokeServer("Draw",{Id=i.Id,Revision=a.Revision}) end end
		else rs.SMMelee:FireServer(act,c) end
		return true
	end
end
rs.ChildAdded:Connect(attach)
for _,v in rs:GetChildren() do attach(v) end