local Service={}
local function clear(character)
	if not character then return end
	for _,previous in ipairs(character:GetChildren()) do
		if previous.Name=="SMHeldItem" then previous:Destroy() end
	end
end
Service.Clear=clear
function Service.CanDraw(character)
	local h=character and character:FindFirstChildOfClass("Humanoid")
	local hand=character and character:FindFirstChild("RightHand")
	if not h or not hand or not hand:IsA("BasePart") or h.Health<=0 or h.SeatPart or h:GetAttribute("SMRagdolled") then return false end
	local state=h:GetState()
	return state~=Enum.HumanoidStateType.Physics and state~=Enum.HumanoidStateType.Ragdoll and state~=Enum.HumanoidStateType.FallingDown and state~=Enum.HumanoidStateType.GettingUp and state~=Enum.HumanoidStateType.PlatformStanding and state~=Enum.HumanoidStateType.Swimming and state~=Enum.HumanoidStateType.Climbing
end
function Service.Attach(character,kind)
	if not Service.CanDraw(character) then return false end
	local hand=character.RightHand
	local model=Instance.new("Model")
	model.Name="SMHeldItem"
	local function piece(name,size,offset,color,material,shape)
		local part=Instance.new("Part")
		part.Name=name;part.Size=size;part.Color=color;part.Material=material or Enum.Material.SmoothPlastic
		if shape then part.Shape=shape end
		part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.Massless=true
		part.CFrame=hand.CFrame*offset
		part.Parent=model
		local weld=Instance.new("WeldConstraint")
		weld.Part0=hand;weld.Part1=part;weld.Parent=part
		return part
	end
	local dark=Color3.fromRGB(38,42,44)
	if kind=="Pistol" then
		piece("Grip",Vector3.new(.24,.45,.26),CFrame.new(0,-.10,-.10),dark)
		piece("Body",Vector3.new(.29,.25,.72),CFrame.new(0,.16,-.32),dark,Enum.Material.Metal)
		piece("Slide",Vector3.new(.30,.14,.76),CFrame.new(0,.34,-.32),Color3.fromRGB(72,77,79),Enum.Material.Metal)
	elseif kind=="Rifle" then
		piece("Grip",Vector3.new(.23,.4,.24),CFrame.new(0,-.08,-.08),dark)
		piece("Receiver",Vector3.new(.30,.32,1.45),CFrame.new(0,.25,-.35),dark,Enum.Material.Metal)
		piece("Stock",Vector3.new(.27,.27,.68),CFrame.new(0,.25,.68),dark)
		piece("Front",Vector3.new(.20,.20,.66),CFrame.new(0,.25,-1.38),dark,Enum.Material.Metal)
	elseif kind=="Flashlight" then
		piece("Handle",Vector3.new(.26,.26,.66),CFrame.new(0,0,-.26),dark)
		local head=piece("Lens",Vector3.new(.34,.34,.18),CFrame.new(0,0,-.65),Color3.fromRGB(110,116,105),Enum.Material.Metal)
		local light=Instance.new("SpotLight")
		light.Name="SMBeam";light.Face=Enum.NormalId.Front;light.Range=30;light.Angle=55;light.Brightness=2;light.Enabled=false;light.Parent=head
	else
		model:Destroy();return false
	end
	clear(character)
	model.Parent=character
	return true
end
function Service.Use(character,kind)
	if not Service.CanDraw(character) then return false end
	local model=character:FindFirstChild("SMHeldItem")
	if not model then return false end
	if kind=="Flashlight" then
		local beam=model:FindFirstChild("SMBeam",true)
		if beam and beam:IsA("SpotLight") then beam.Enabled=not beam.Enabled;return true end
	end
	return false
end
return table.freeze(Service)
