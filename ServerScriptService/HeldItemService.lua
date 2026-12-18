local mountWeapon=require(script.Parent.ArsenalModels)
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
function Service.Attach(character,kind,profile)
	if not Service.CanDraw(character) then return false end
	local hand=character.RightHand
	local model=Instance.new("Model")
	model.Name="SMHeldItem"
	model:SetAttribute("WeaponProfile",profile or "")
	-- Place the actual grip center at the palm, with the barrel along the hand’s distal axis.
	if profile and mountWeapon(model,hand,profile) then
		clear(character)
		model.Parent=character
		return true
	end
	local mount=CFrame.identity
	if kind=="Pistol" then
		local attachment=hand:FindFirstChild("RightGripAttachment")
		local palm=attachment and attachment:IsA("Attachment") and attachment.Position or Vector3.new(0,-hand.Size.Y*.25,0)
		local gripCenter=profile=="revolver_heavy" and Vector3.new(0,-.10,-.06) or Vector3.new(0,-.10,-.10)
		mount=CFrame.new(palm)*CFrame.Angles(-math.pi/2,0,0)*CFrame.new(-gripCenter)
	end
	local function piece(name,size,offset,color,material,shape)
		local part=Instance.new("Part")
		part.Name=name;part.Size=size;part.Color=color;part.Material=material or Enum.Material.SmoothPlastic
		if shape then part.Shape=shape end
		part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.Massless=true
		part.CFrame=hand.CFrame*mount*offset
		part.Parent=model
		local weld=Instance.new("WeldConstraint")
		weld.Part0=hand;weld.Part1=part;weld.Parent=part
		return part
	end
	local dark=Color3.fromRGB(38,42,44)
	if kind=="Pistol" then
		local metal=Enum.Material.Metal
		local steel=Color3.fromRGB(87,91,96)
		if profile=="revolver_heavy" then
			model.PrimaryPart=piece("Grip",Vector3.new(.29,.48,.32),CFrame.new(0,-.10,-.06)*CFrame.Angles(math.rad(-12),0,0),Color3.fromRGB(69,46,33))
			piece("Frame",Vector3.new(.30,.31,.48),CFrame.new(0,.19,-.20),steel,metal)
			piece("Cylinder",Vector3.new(.34,.40,.40),CFrame.new(0,.23,-.35)*CFrame.Angles(0,math.pi/2,0),steel,metal,Enum.PartType.Cylinder)
			piece("Barrel",Vector3.new(.24,.24,.76),CFrame.new(0,.29,-.88),steel,metal)
			piece("TopRib",Vector3.new(.14,.065,.80),CFrame.new(0,.44,-.87),dark,metal)
			piece("FrontSight",Vector3.new(.09,.08,.08),CFrame.new(0,.51,-1.22),dark,metal)
			piece("Hammer",Vector3.new(.12,.16,.13),CFrame.new(0,.40,.04),dark,metal)
		else
			model.PrimaryPart=piece("Grip",Vector3.new(.24,.45,.29),CFrame.new(0,-.10,-.10)*CFrame.Angles(math.rad(-10),0,0),dark)
			piece("Frame",Vector3.new(.28,.21,.72),CFrame.new(0,.16,-.32),dark)
			piece("Slide",Vector3.new(.30,.19,.78),CFrame.new(0,.35,-.32),steel,metal)
			piece("MagazineBase",Vector3.new(.28,.07,.32),CFrame.new(0,-.34,-.06),dark)
			piece("FrontSight",Vector3.new(.07,.06,.08),CFrame.new(0,.47,-.65),dark,metal)
			piece("RearSight",Vector3.new(.18,.06,.08),CFrame.new(0,.47,.02),dark,metal)
		end
		piece("GuardBottom",Vector3.new(.10,.055,.31),CFrame.new(0,-.04,-.39),dark,metal)
		piece("GuardFront",Vector3.new(.10,.21,.055),CFrame.new(0,.06,-.52),dark,metal)
		local muzzle=Instance.new("Attachment")
		muzzle.Name="Muzzle"
		local barrel=model:FindFirstChild(profile=="revolver_heavy" and "Barrel" or "Slide")
		muzzle.Position=Vector3.new(0,0,-barrel.Size.Z/2)
		muzzle.Parent=barrel
	elseif kind=="Rifle" then
		piece("Grip",Vector3.new(.23,.4,.24),CFrame.new(0,-.08,-.08),dark)
		piece("Receiver",Vector3.new(.30,.32,1.45),CFrame.new(0,.25,-.35),dark,Enum.Material.Metal)
		piece("Stock",Vector3.new(.27,.27,.68),CFrame.new(0,.25,.68),dark)
		piece("Front",Vector3.new(.20,.20,.66),CFrame.new(0,.25,-1.38),dark,Enum.Material.Metal)
	local muzzle=Instance.new("Attachment")
		muzzle.Name="Muzzle"
		muzzle.Position=Vector3.new(0,0,-.33)
		muzzle.Parent=model.Front
	elseif kind=="ArmorPlate" then
		model.PrimaryPart=piece("Plate",Vector3.new(.85,1.05,.13),CFrame.new(0,-.3,-.13),Color3.fromRGB(65,71,66))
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
