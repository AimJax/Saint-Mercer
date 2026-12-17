if not game.RunService:IsStudio() then return end
local rs=game.ReplicatedStorage
local function attach(o)
	if o.Name~="AfterHoursPair" or not o:IsA("RemoteFunction") then return end
	o.OnClientInvoke=function(action,req)
		if action=="Pickup" then
			local bag=workspace.SMWorldItems:GetChildren()[1]
			local prompt=bag and bag:FindFirstChild("ProximityPrompt")
			if not prompt then return false end
			prompt:InputHoldBegin()
			task.wait(.1)
			prompt:InputHoldEnd()
			return true
		end
		return rs.SMInventory:InvokeServer(action,req)
	end
end
rs.ChildAdded:Connect(attach)
for _,o in rs:GetChildren() do attach(o) end
