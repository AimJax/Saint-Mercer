local mountWeapon=require(script.Parent.ArsenalModels)
local RS=game:GetService("ReplicatedStorage")
local Items=require(script.Parent:WaitForChild("ItemService"))
local Service={}
local order={"Armor","Holster","Sling"}
local olive=Color3.fromRGB(65,76,55)
local dark=Color3.fromRGB(38,43,36)
local function piece(model,anchor,name,size,offset,color)
	local p=Instance.new("Part")
	p.Name=name;p.Size=size;p.Color=color;p.Material=Enum.Material.Fabric
	p.Anchored=false;p.Massless=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
	p.CFrame=anchor.CFrame*offset
	p.Parent=model
	local weld=Instance.new("WeldConstraint")
	weld.Part0=anchor;weld.Part1=p;weld.Parent=p
end
-- Optional templates: ReplicatedStorage/EquipmentModels/<DefinitionId>.
-- Model pivot is authored relative to the attachment anchor at zero offset.
local function custom(model,anchor,id)
	local folder=RS:FindFirstChild("EquipmentModels")
	local template=folder and folder:FindFirstChild(id)
	if not template or not template:IsA("Model") then return false end
	local clone=template:Clone()
	-- Templates are visual-only; discard executable and physics-driving objects.
	for _,v in ipairs(clone:GetDescendants()) do
		if v:IsA("LuaSourceContainer") or v:IsA("JointInstance") or v:IsA("Constraint") or v:IsA("WeldConstraint") or v:IsA("BodyMover") then v:Destroy() end
	end
	clone:PivotTo(anchor.CFrame)
	local count=0
	for _,p in ipairs(clone:GetDescendants()) do
		if p:IsA("BasePart") then
			count+=1
			p.Anchored=false;p.Massless=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
			local weld=Instance.new("WeldConstraint")
			weld.Part0=anchor;weld.Part1=p;weld.Parent=p
		end
	end
	if count==0 then clone:Destroy();return false end
	clone.Parent=model
	return true
end
function Service.Refresh(character,equipped)
	if not character then return end
	for _,slot in ipairs(order) do
		local name="SMEquipment_"..slot
		local old=character:FindFirstChild(name)
		local item=Items.Get(equipped[slot])
		local anchor=character:FindFirstChild(slot=="Holster" and "LowerTorso" or "UpperTorso")
		if not item or not anchor or not anchor:IsA("BasePart") then
			if old then old:Destroy() end
			continue
		end
		-- Rebuild on explicit refresh to accommodate appearance/body scaling changes.
		if old then old:Destroy() end
		local model=Instance.new("Model");model.Name=name
		model:SetAttribute("DefinitionId",item.DefinitionId)
		local w,h,z=anchor.Size.X,anchor.Size.Y,anchor.Size.Z
		local function add(n,size,offset,color) piece(model,anchor,n,size,offset,color) end
		if not custom(model,anchor,item.DefinitionId) then
			if slot=="Armor" then
				for _,side in ipairs({-1,1}) do
					add(side==-1 and "FrontPanel" or "BackPanel",Vector3.new(w*.86,h*.79,.18),CFrame.new(0,-h*.04,side*(z/2+.12)),olive)
					add("Shoulder",Vector3.new(w*.16,.13,z+.32),CFrame.new(side*w*.29,h*.43,0),dark)
					add("SideBand",Vector3.new(.12,h*.32,z+.25),CFrame.new(side*w*.46,-h*.22,0),dark)
				end
				add("FrontPocket",Vector3.new(w*.67,h*.28,.12),CFrame.new(0,-h*.20,-z/2-.27),dark)
			elseif slot=="Holster" then
				add("BeltMount",Vector3.new(.18,h*.40,.24),CFrame.new(w*.51,0,0),dark)
				add("HolsterBody",Vector3.new(.29,.53,.36),CFrame.new(w*.57,-h*.36,-.06),dark)
				add("Retention",Vector3.new(.32,.08,.38),CFrame.new(w*.57,-h*.22,-.06),olive)
			elseif slot=="Sling" then
				local length=math.sqrt((w*.72)^2+(h*.86)^2)
				local angle=math.atan2(w*.72,h*.86)
				for _,side in ipairs({-1,1}) do
					add("SlingStrap",Vector3.new(.11,length,.065),CFrame.new(0,0,side*(z/2+.34))*CFrame.Angles(0,0,-angle),dark)
				end
				add("ShoulderLink",Vector3.new(.11,.09,z+.68),CFrame.new(w*.36,h*.45,0),dark)
				add("LowerLink",Vector3.new(.11,.09,z+.68),CFrame.new(-w*.36,-h*.45,0),dark)
			end
		end
		model.Parent=character
	end
end
function Service.SetSidearm(character,definitionId)
	if not character then return end
	local existing=character:FindFirstChild("SMHolsteredSidearm")
	local holster=character:FindFirstChild("SMEquipment_Holster")
	local anchor=character:FindFirstChild("LowerTorso")
	if not definitionId or not holster or not anchor then
		if existing then existing:Destroy() end
		return
	end
	if existing and existing:GetAttribute("DefinitionId")==definitionId then return end
	if existing then existing:Destroy() end
	local model=Instance.new("Model");model.Name="SMHolsteredSidearm"
	model:SetAttribute("DefinitionId",definitionId)
	local w,h=anchor.Size.X,anchor.Size.Y
	local offset=CFrame.new(w*.57,-h*.36,-.06)
	if mountWeapon(model,anchor,definitionId,offset*CFrame.new(0,.31,.21)*CFrame.Angles(-math.pi/2,0,0)) then
		model.Parent=character
		return
	end
	if definitionId=="revolver_heavy" then
		piece(model,anchor,"Grip",Vector3.new(.29,.40,.32),offset*CFrame.new(0,.40,.10),Color3.fromRGB(69,46,33))
		piece(model,anchor,"Cylinder",Vector3.new(.36,.34,.36),offset*CFrame.new(0,.15,-.09),Color3.fromRGB(87,91,96))
		piece(model,anchor,"Barrel",Vector3.new(.22,.74,.22),offset*CFrame.new(0,-.26,-.09),Color3.fromRGB(87,91,96))
	else
		piece(model,anchor,"Grip",Vector3.new(.24,.33,.28),offset*CFrame.new(0,.37,.08),dark)
		piece(model,anchor,"Slide",Vector3.new(.25,.45,.18),offset*CFrame.new(0,.04,-.09),Color3.fromRGB(72,77,79))
	end
	model.Parent=character
end
function Service.SetPrimary(character,definitionId)
	if not character then return end
	local existing=character:FindFirstChild("SMSlungPrimary")
	local sling=character:FindFirstChild("SMEquipment_Sling")
	local anchor=character:FindFirstChild("UpperTorso")
	local backpack=character:FindFirstChild("SMBackpack")~=nil
	if not definitionId or not sling or not anchor then
		if existing then existing:Destroy() end
		return
	end
	if existing and existing:GetAttribute("DefinitionId")==definitionId and existing:GetAttribute("Backpack")==backpack then return end
	if existing then existing:Destroy() end
	local model=Instance.new("Model");model.Name="SMSlungPrimary"
	model:SetAttribute("DefinitionId",definitionId)
	model:SetAttribute("Backpack",backpack)
	local offset=CFrame.new(0,0,anchor.Size.Z/2+(backpack and 1.05 or .34))*CFrame.Angles(0,0,math.rad(-32))
	if mountWeapon(model,anchor,definitionId,offset*CFrame.new(0,.43,0)*CFrame.Angles(-math.pi/2,0,0)) then
		model.Parent=character
		return
	end
	piece(model,anchor,"Receiver",Vector3.new(.32,1.45,.28),offset,dark)
	piece(model,anchor,"Stock",Vector3.new(.28,.65,.25),offset*CFrame.new(0,.98,0),dark)
	piece(model,anchor,"Front",Vector3.new(.19,.68,.19),offset*CFrame.new(0,-1.05,0),Color3.fromRGB(72,77,79))
	piece(model,anchor,"Grip",Vector3.new(.35,.24,.25),offset*CFrame.new(.22,.18,0),dark)
	model.Parent=character
end
return table.freeze(Service)
