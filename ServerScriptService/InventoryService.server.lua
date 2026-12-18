local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Items = require(script.Parent:WaitForChild("ItemService"))
local Definitions = require(RS:WaitForChild("ItemDefinitions"))
local Database = require(RS:WaitForChild("ClothingDatabase"))
local Clothing = require(script.Parent:WaitForChild("ClothingService"))
local remote = Instance.new("RemoteFunction")
remote.Name = "SMInventory"
local inventories = {}
local motion = Instance.new("RemoteEvent")
motion.Name = "SMItemMotion"
motion.Parent = RS
local function cue(inv,name)
	if inv.player.Character then motion:FireAllClients(inv.player.Character,name) end
end
local drops = Instance.new("Folder")
drops.Name = "SMWorldItems"
drops.Parent = workspace
local Containers = require(script.Parent:WaitForChild("ContainerService"))
local Bags=require(script.Parent:WaitForChild("BackpackService"))
local Held=require(script.Parent:WaitForChild("HeldItemService"))
local GearVisuals=require(script.Parent:WaitForChild("EquipmentVisualService"))
local heldRemote=Instance.new("RemoteEvent")
heldRemote.Name="SMHeldAction"
local Profiles=require(RS:WaitForChild("WeaponDefinitions"))
local Sidearm=require(RS:WaitForChild("HandlingProfiles")).Pistol
local Animations=require(RS:WaitForChild("AnimationConfig"))
local History=require(script.Parent:WaitForChild("CombatHistory"))
local result=Instance.new("RemoteEvent")
result.Name="SMCombatResult"
result.Parent=RS
local Damage=require(script.Parent:WaitForChild("DamageService"))
local fireRemote=Instance.new("RemoteEvent")
fireRemote.Name="SMWeaponFire"
local stanceRemote=Instance.new("RemoteEvent")
stanceRemote.Name="SMWeaponStance"
local function bagContainer(inv)
	return inv.equipped.Backpack and Bags.Get(inv.equipped.Backpack)
end
local function holsterContainer(inv)
	return inv.equipped.Holster and Bags.Get(inv.equipped.Holster)
end
local function slingContainer(inv)
	return inv.equipped.Sling and Bags.Get(inv.equipped.Sling)
end
local function armorContainer(inv)
	return inv.equipped.Armor and Bags.Get(inv.equipped.Armor)
end
local function publishArmor(inv)
	local storage=armorContainer(inv)
	local contents=storage and Containers.Snapshot(storage)
	local capacity=contents and math.floor(contents.Width/2) or 0
	local total,maximum=0,0
	local ids={}
	for _,plate in ipairs(contents and contents.Items or {}) do
		total+=plate.Condition
		maximum+=Definitions[plate.DefinitionId].MaxCondition
		table.insert(ids,plate.Id)
	end
	table.sort(ids)
	local signature=table.concat(ids,",")
	local ratio=maximum>0 and math.clamp(total/maximum,0,1) or 0
	-- Replicate state atomically as one attribute; revision changes on plate exchange.
	if inv.armorSignature~=signature then
		inv.armorSignature=signature
		inv.armorSerial=(inv.armorSerial or 0)+1
	end
	inv.player:SetAttribute("SMArmorHUD",string.format("%d|%d|%.6f|%d",capacity,#ids,ratio,inv.armorSerial or 0))
end
-- Fictional game balance: installed front plate absorbs up to 80% of
-- upper-torso damage, limited by its remaining condition.
local function mitigateArmor(humanoid,region,base,position,torsoFrame)
	if region~="UpperTorso" or humanoid.Health<=0 then return base,0 end
	local char=humanoid.Parent
	if not char or char:FindFirstChildOfClass("ForceField") then return base,0 end
	local targetPlayer=Players:GetPlayerFromCharacter(char)
	local targetInv=targetPlayer and inventories[targetPlayer]
	local torso=char:FindFirstChild("UpperTorso")
	if not targetInv or not torso then return base,0 end
	-- Basic carrier has front coverage only; use the impact point in torso space.
	if (torsoFrame or torso.CFrame):PointToObjectSpace(position).Z>-.05 then return base,0 end
	local storage=armorContainer(targetInv)
	local contents=storage and Containers.Snapshot(storage)
	if not contents then return base,0 end
	for _,plate in ipairs(contents.Items) do
		local def=Definitions[plate.DefinitionId]
		if def and def.PlateType and plate.Condition>0 and Containers.GetLocation(plate.Id)==storage then
			local absorbed=math.min(base*.8,plate.Condition)
			if Items.SetCondition(plate.Id,math.max(0,plate.Condition-absorbed)) then
				targetInv.revision+=1
				publishArmor(targetInv)
				humanoid:SetAttribute("SMLastArmorAbsorbed",absorbed)
				return base-absorbed,absorbed,plate.Condition<=absorbed
			end
		end
	end
	return base,0
end
-- Spare plates may be assigned only while in personal or equipped backpack storage.
local function carriedHoldable(inv,id)
	if type(id)~="string" then return nil end
	local item=Items.Get(id)
	local location=Containers.GetLocation(id)
	if not item or not location or (location~=inv.container and location~=bagContainer(inv) and location~=holsterContainer(inv) and location~=slingContainer(inv)) then return nil end
	local d=Definitions[item.DefinitionId]
	if d and d.HoldType=="ArmorPlate" and location~=inv.container and location~=bagContainer(inv) then return nil end
	if d and d.HoldType then return d end
end
local function sidearmId(inv)
	local storage=holsterContainer(inv)
	local contents=storage and Containers.Snapshot(storage)
	local pistol=contents and contents.Items[1]
	return pistol and pistol.Id
end
local function primaryId(inv)
	local storage=slingContainer(inv)
	local contents=storage and Containers.Snapshot(storage)
	return contents and contents.Items[1] and contents.Items[1].Id
end
local function dedicated(inv,id)
	return id~=nil and (id==sidearmId(inv) or id==primaryId(inv))
end
local function shortcutHoldable(inv,id)
	if dedicated(inv,id) then return nil end
	return carriedHoldable(inv,id)
end
local function refreshSidearm(inv)
	local storage=holsterContainer(inv)
	local contents=storage and Containers.Snapshot(storage)
	local pistol=contents and contents.Items[1]
	inv.player:SetAttribute("SMSidearmId",pistol and pistol.Id or "")
	inv.player:SetAttribute("SMSidearmName",pistol and Definitions[pistol.DefinitionId].Name or "")
	GearVisuals.SetSidearm(inv.player.Character,pistol and pistol.Id~=inv.held and pistol.DefinitionId or nil)
	local rifle=Items.Get(primaryId(inv))
	inv.player:SetAttribute("SMPrimaryId",rifle and rifle.Id or "")
	inv.player:SetAttribute("SMPrimaryName",rifle and Definitions[rifle.DefinitionId].Name or "")
	GearVisuals.SetPrimary(inv.player.Character,rifle and rifle.Id~=inv.held and rifle.DefinitionId or nil)
end
local function publishStance(inv,requested)
	local character=inv.player.Character
	local h=character and character:FindFirstChildOfClass("Humanoid")
	local d=carriedHoldable(inv,inv.held)
	local state="Holstered"
	if d and (d.HoldType=="Pistol" or d.HoldType=="Rifle") and Held.CanDraw(character) then
		state="LowReady"
		if requested=="Sprint" and h and not h:GetAttribute("SMCrouched") then state="Sprint"
		elseif requested=="Aiming" and h and h.FloorMaterial~=Enum.Material.Air then state="Aiming" end
	end
	inv.player:SetAttribute("SMWeaponState",state)
	return state
end
local function cancelReload(inv)
	inv.reload=nil
	inv.player:SetAttribute("SMReloadEnd",nil)
end
local function publishHeld(inv)
	if inv.reload and inv.reload.id~=inv.held then cancelReload(inv) end
	local active=inv.held and Items.Get(inv.held)
	local def=active and Definitions[active.DefinitionId]
	local stats=def and Profiles[def.WeaponProfile]
	inv.player:SetAttribute("SMRounds",stats and (active.Rounds or stats.Capacity) or nil)
	local d=carriedHoldable(inv,inv.ready)
	for slot=1,5 do
		local id=inv.hotbar[slot]
		local def=shortcutHoldable(inv,id)
		inv.player:SetAttribute("SMHotbarId"..slot,def and id or "")
		inv.player:SetAttribute("SMHotbarName"..slot,def and def.Name or "")
	end
	inv.player:SetAttribute("SMHeldId",inv.held or "")
	inv.player:SetAttribute("SMReadyItem",d and d.Name or "")
	inv.player:SetAttribute("SMHeldItem",inv.held and d and d.Name or "")
	inv.player:SetAttribute("SMHeldKind",inv.held and d and d.HoldType or "")
	inv.player:SetAttribute("SMHeldWeaponProfile",inv.held and d and d.WeaponProfile or "")
	refreshSidearm(inv)
	publishStance(inv,inv.stance)
end
local function cancelTransfer(inv)
	local transfer=inv.transfer
	inv.transfer=nil
	inv.player:SetAttribute("SMWeaponTransition",nil)
	if transfer then
		if transfer.marker then transfer.marker:Disconnect() end
		if transfer.stopped then transfer.stopped:Disconnect() end
		transfer.track:Stop(.08);transfer.track:Destroy()
	end
end
local function holster(inv)
	cancelTransfer(inv)
	inv.held=nil
	inv.stance=nil
	Held.Clear(inv.player.Character)
	publishHeld(inv)
end
local function assigned(inv,id)
	if not id then return false end
	for i=1,5 do if inv.hotbar[i]==id then return true end end
	return false
end
local function reconcileHeld(inv)
	local transfer=inv.transfer
	if transfer then
		local h=transfer.character:FindFirstChildOfClass("Humanoid")
		if inv.player.Character~=transfer.character or not Held.CanDraw(transfer.character) or sidearmId(inv)~=transfer.id
			or not h or h:GetAttribute("SMCrouched") or h:GetAttribute("SMProne") or h.FloorMaterial==Enum.Material.Air or h.MoveDirection.Magnitude>.05 then
			cancelTransfer(inv)
		end
	end
	local changed=false
	for slot=1,5 do
		if inv.hotbar[slot] and not shortcutHoldable(inv,inv.hotbar[slot]) then inv.hotbar[slot]=nil;changed=true end
	end
	if changed then publishHeld(inv) end
	if inv.ready and (not carriedHoldable(inv,inv.ready) or (not dedicated(inv,inv.ready) and not assigned(inv,inv.ready))) then
		inv.ready=nil
		holster(inv)
	elseif inv.held and (inv.held~=inv.ready or not Held.CanDraw(inv.player.Character) or not inv.player.Character:FindFirstChild("SMHeldItem")) then
		holster(inv)
	end
end
local function assignSlot(inv,slot,id)
	if type(slot)~="number" or slot%1~=0 or slot<1 or slot>5 then return false end
	if id~=nil and not shortcutHoldable(inv,id) then return false end
	if id then for i=1,5 do if inv.hotbar[i]==id then inv.hotbar[i]=nil end end end
	inv.hotbar[slot]=id
	-- Clear or replace the active shortcut without leaving an orphaned held item.
	-- Moving the same item between slots preserves its drawn state.
	if inv.ready and (not dedicated(inv,inv.ready) and not assigned(inv,inv.ready)) then
		inv.ready=nil
		holster(inv)
	else
		publishHeld(inv)
	end
	return true
end
local function drawHeld(inv,id)
	local d=carriedHoldable(inv,id)
	if not d or not Held.CanDraw(inv.player.Character) then return false end
	local previous=Profiles[inv.player:GetAttribute("SMHeldWeaponProfile")]
	local nextProfile=Profiles[d.WeaponProfile]
	inv.readyAt=os.clock()+(previous and previous.LowerTime or 0)+(nextProfile and inv.held~=id and nextProfile.RaiseTime or 0)
	if inv.held==id then holster(inv);if d.HoldType=="Rifle" then cue(inv,"RifleHolster") end;return true end
	local alreadyAssigned=false
	for i=1,5 do if inv.hotbar[i]==id then alreadyAssigned=true end end
	if not dedicated(inv,id) and not alreadyAssigned then
		local slot=1
		for i=1,5 do if not inv.hotbar[i] then slot=i;break end end
		assignSlot(inv,slot,id)
	end
	if not Held.Attach(inv.player.Character,d.HoldType,d.WeaponProfile) then return false end
	if d.HoldType=="Flashlight" then cue(inv,"FlashlightRaise") elseif d.HoldType=="Rifle" then cue(inv,"RifleDraw") end
	inv.ready=id
	inv.held=id
	inv.stance=nil
	publishHeld(inv)
	return true
end
-- Animate dedicated hip-holster transfers only in their validated standing-idle posture.
-- All inventory removal and emergency cleanup paths retain immediate authoritative cleanup.
local function animateSidearm(inv,id)
	local char=inv.player.Character
	local h=char and char:FindFirstChildOfClass("Humanoid")
	local animator=h and h:FindFirstChildOfClass("Animator")
	if inv.transfer then return end
	if not animator or not Held.CanDraw(char) or h:GetAttribute("SMCrouched") or h:GetAttribute("SMProne")
		or h.FloorMaterial==Enum.Material.Air or h.MoveDirection.Magnitude>.05
		or (inv.held and inv.held~=id) or inv.stance=="Aiming" then
		drawHeld(inv,id);return
	end
	cancelReload(inv)
	local drawing=inv.held~=id
	local entry=Animations[drawing and Sidearm.Draw or Sidearm.Holster]
	local anim=Instance.new("Animation");anim.AnimationId="rbxassetid://"..entry.Id
	local ok,track=pcall(function() return animator:LoadAnimation(anim) end)
	anim:Destroy()
	if not ok then drawHeld(inv,id);return end
	track.Priority=Enum.AnimationPriority.Action2;track.Looped=false
	local transfer={character=char,id=id,track=track,applied=false}
	inv.transfer=transfer
	inv.stance="LowReady"
	inv.player:SetAttribute("SMWeaponTransition",drawing and "Drawing" or "Holstering")
	inv.player:SetAttribute("SMAimPitch",0)
	publishStance(inv,inv.stance)
	local function valid()
		return inventories[inv.player]==inv and inv.transfer==transfer and inv.player.Character==char
			and Held.CanDraw(char) and sidearmId(inv)==id
	end
	local function apply()
		if not valid() or transfer.applied then return end
		transfer.applied=true
		if drawing then
			drawHeld(inv,id)
		else
			-- Keep the transition track alive until its follow-through finishes.
			inv.held=nil;inv.stance=nil;Held.Clear(char);publishHeld(inv)
		end
	end
	local function finish()
		if inv.transfer~=transfer then return end
		if valid() then apply() end
		cancelTransfer(inv)
	end
	transfer.marker=track:GetMarkerReachedSignal(drawing and "DrawAttach" or "HolsterAttach"):Connect(apply)
	transfer.stopped=track.Stopped:Connect(finish)
	track:Play(.12,1,1)
	-- Fallback for missing markers or an unavailable asset; never trust a client marker.
	-- A missing marker is handled at completion; the watchdog also covers load failure.
	task.delay(2,finish)
end
local worldBags={}
local opened=Instance.new("RemoteEvent")
opened.Name="SMInspectBag"
opened.Parent=RS
local function nearby(inv,part)
	local char=inv.player.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local h=char and char:FindFirstChildOfClass("Humanoid")
	if not (part and part.Parent==drops and root and h and h.Health>0 and not h:GetAttribute("SMRagdolled") and (root.Position-part.Position).Magnitude<=8) then return false end
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances={char,drops}
	params.RespectCanCollide=true
	return not workspace:Raycast(root.Position,part.Position-root.Position,params)
end
local function canUseWorld(inv,part)
	if not inv or inv.busy or inv.transfer or inv.player:GetAttribute("SMReloadEnd") then return false end
	local char=inv.player.Character
	local h=char and char:FindFirstChildOfClass("Humanoid")
	return h and not h.SeatPart and nearby(inv,part)
end
local function canInspect(inv,id)
	if type(id)~="string" then return false end
	local item=Items.Get(id)
	if not item or not Definitions[item.DefinitionId].ContainerType then return false end
	return Containers.GetLocation(id)==inv.container or nearby(inv,worldBags[id])
end
local function inspected(inv)
	if canInspect(inv,inv.inspect) then return Bags.Get(inv.inspect) end
	inv.inspect=nil
end
local function accessible(inv,id)
	return id~=nil and (id==inv.container or id==bagContainer(inv) or id==holsterContainer(inv) or id==slingContainer(inv) or id==armorContainer(inv) or id==inspected(inv))
end
local function changed(inv,source,dest)
	inv.revision+=1
	-- Other viewers of the same ground bag must refresh before mutating it.
	for _,other in pairs(inventories) do
		if other~=inv then
			local c=inspected(other)
			if c and (c==source or c==dest) then other.revision+=1 end
		end
	end
end
-- Exchange one installed plate with the held spare in its exact former grid space.
-- All layout checks precede mutation; no yielding occurs during the transaction.
local function usePlate(inv,spare)
	local id=spare or inv.held
	local item=Items.Get(id)
	local source=Containers.GetLocation(id)
	local dest=armorContainer(inv)
	local char=inv.player.Character
	local h=char and char:FindFirstChildOfClass("Humanoid")
	if not item or not Definitions[item.DefinitionId].PlateType or item.Condition<=0
		or not source or (source~=inv.container and source~=bagContainer(inv)) or not dest
		or not Held.CanDraw(char) or not h or h.FloorMaterial==Enum.Material.Air then return false end
	local root=char:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local velocity=root.AssemblyLinearVelocity
	if Vector3.new(velocity.X,0,velocity.Z).Magnitude>8 then return false end
	local spareLayout=Containers.GetPositions(source)
	local plateLayout=Containers.GetPositions(dest)
	local previousSpare=spareLayout[id]
	if not previousSpare or not plateLayout then return false end
	local placement=Containers.FindFree(dest,item)
	if placement then
		if not Containers.Transfer(source,dest,id,placement.X,placement.Y,placement.Rotated) then return false end
	else
		local oldId,oldPlacement,oldItem
		for installedId,p in pairs(plateLayout) do
			local installed=Items.Get(installedId)
			if installed and (not oldItem or installed.Condition<oldItem.Condition) then
				oldId,oldPlacement,oldItem=installedId,p,installed
			end
		end
		if not oldItem or item.Condition<=oldItem.Condition then return false end
		local newSource=table.clone(spareLayout)
		local newDest=table.clone(plateLayout)
		newSource[id]=nil
		newDest[oldId]=nil
		if not Containers.Fits(source,oldItem,previousSpare.X,previousSpare.Y,previousSpare.Rotated,nil,newSource)
			or not Containers.Fits(dest,item,oldPlacement.X,oldPlacement.Y,oldPlacement.Rotated,nil,newDest) then return false end
		-- Release both original items before assigning their new locations.
		if not Containers.Replace(source,newSource) then return false end
		if not Containers.Replace(dest,newDest) then Containers.Replace(source,spareLayout);return false end
		newSource[oldId]=previousSpare
		newDest[id]=oldPlacement
		if not Containers.Replace(source,newSource) then
			Containers.Replace(dest,plateLayout);Containers.Replace(source,spareLayout);return false
		end
		if not Containers.Replace(dest,newDest) then
			newSource[oldId]=nil
			Containers.Replace(source,newSource);Containers.Replace(dest,plateLayout);Containers.Replace(source,spareLayout);return false
		end
	end
	changed(inv,source,dest)
	if not spare or inv.held==id then inv.ready=nil holster(inv) end
	reconcileHeld(inv)
	publishArmor(inv)
	return true
end
local QA = RunService:IsStudio() or game.PlaceId == 133351465612805
local function integer(v) return type(v) == "number" and v >= 1 and v <= 120 and v % 1 == 0 end
local function snapshot(inv, reason)
	publishArmor(inv)
	reconcileHeld(inv)
	local result=Containers.Snapshot(inv.container)
	local equipped={}
	for slot,id in pairs(inv.equipped) do equipped[slot]=Items.Get(id) end
	result.Equipped=equipped
	result.Hotbar={}
	for slot=1,5 do result.Hotbar[tostring(slot)]=inv.hotbar[slot] or "" end
	result.ReadyItem=inv.ready
	result.HeldItem=inv.held
	local inspect=inspected(inv)
	if inspect then
		result.Inspected=Containers.Snapshot(inspect)
		result.Inspected.BagId=inv.inspect
		result.Inspected.Ground=worldBags[inv.inspect]~=nil
	end
	local bag=bagContainer(inv)
	if bag then result.Backpack=Containers.Snapshot(bag) end
	local holsterStorage=holsterContainer(inv)
	if holsterStorage then result.Holster=Containers.Snapshot(holsterStorage) end
	local slingStorage=slingContainer(inv)
	if slingStorage then result.Sling=Containers.Snapshot(slingStorage) end
	local armorStorage=armorContainer(inv)
	if armorStorage then result.Armor=Containers.Snapshot(armorStorage) end
	local carried=result.Weight
	for _,item in ipairs(result.Items) do
		local storage=Bags.Get(item.Id)
		if storage then carried+=Containers.Snapshot(storage).Weight end
	end
	for _,item in pairs(equipped) do carried+=Items.GetWeight(item.Id) end
	if result.Backpack then carried+=result.Backpack.Weight end
	if result.Holster then carried+=result.Holster.Weight end
	if result.Sling then carried+=result.Sling.Weight end
	if result.Armor then carried+=result.Armor.Weight end
	result.CarriedWeight=carried
	result.Revision=inv.revision
	result.Error=reason
	return result
end
local arsenal
if QA then
	local id,storage,box=require(script.Parent.ArsenalSupply)(drops,function(player,part,key,container,refill)
		local inv=inventories[player]
		if not canUseWorld(inv,part) then return false end
		inv.inspect=key
		if refill then refill() changed(inv,container,container) else inv.revision+=1 end
		opened:FireClient(player,snapshot(inv))
		return true
	end)
	arsenal=storage
	worldBags[id]=box
end
local function setup(player)
	if inventories[player] then return end
	local inv = {player=player,container=assert(Containers.Create("Personal",player.UserId)),equipped={},hotbar={},revision=0,last=0,busy=false}
	inventories[player] = inv
	publishArmor(inv)
	publishHeld(inv)
	local function attach(character)
		cancelTransfer(inv)
		inv.held=nil
		Held.Clear(character)
		publishHeld(inv)
		character:WaitForChild("UpperTorso",10)
		if inventories[player]~=inv or player.Character~=character then return end
		local function refresh()
			if inventories[player]~=inv or player.Character~=character then return end
			if character:GetAttribute("WardrobeReady") then
				Bags.Attach(character,inv.equipped.Backpack)
				GearVisuals.Refresh(character,inv.equipped)
				refreshSidearm(inv)
			end
		end
		character:GetAttributeChangedSignal("WardrobeReady"):Connect(refresh)
		refresh()
	end
	player.CharacterAdded:Connect(attach)
	if player.Character then task.spawn(attach,player.Character) end
	for slot,definition in pairs(Database.Slots) do
		local item=Items.Create(definition.Starter,1)
		if item then inv.equipped[slot]=item.Id end
	end
	if QA then
		local qaBag
		for _, entry in ipairs({{"test_rifle",1},{"weapon_sling",1},{"pistol_holster",1},{"pistol_9mm",1},{"revolver_heavy",1},{"flashlight",1},{"armor_carrier",1},{"backpack",1},{"armor_plate",1},{"armor_plate",1},{"bandage",5},{"bandage",2},{"test_magazine",1},{"test_ammunition",40},{"alternate_bottom",1},{"medkit",1},{"water_bottle",1},{"test_ammunition",20}}) do
			local item = Items.Create(entry[1],entry[2])
			if not item then continue end
			local dest=inv.container
			local p=Containers.FindFree(dest,item)
			if not p and qaBag and entry[1]=="armor_plate" then
				dest=Bags.Get(qaBag);p=Containers.FindFree(dest,item)
			end
			local positions=Containers.GetPositions(dest)
			if p then positions[item.Id]=p end
			if not p or not Containers.Replace(dest,positions) then Items.Destroy(item.Id)
			elseif entry[1]=="backpack" then qaBag=item.Id end
		end
	end
end
Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(function(player)
	local inv = inventories[player]
	if inv then
		cancelTransfer(inv)
		local positions=Containers.GetPositions(inv.container)
		Containers.Replace(inv.container,{})
		Containers.Destroy(inv.container)
		for id in pairs(positions) do Bags.DestroyItem(id) end
		for _,id in pairs(inv.equipped) do Bags.DestroyItem(id) end
	end
	inventories[player]=nil
end)
for _, player in ipairs(Players:GetPlayers()) do setup(player) end
remote.OnServerInvoke = function(player, action, request)
	local inv = inventories[player]
	if not inv then return nil end
	if inv.busy or (action~="Get" and os.clock()<(inv.punchUntil or 0)) then return snapshot(inv,"Equipment update in progress") end
	local now = os.clock()
	if now-inv.last < 0.12 then return snapshot(inv,"Slow down") end
	inv.last=now
	if action=="Get" then return snapshot(inv) end
	if inv.transfer then return snapshot(inv,"Weapon transition in progress") end
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not h or h.Health<=0 or h:GetAttribute("SMRagdolled") then return snapshot(inv,"Unavailable") end
	if type(request)~="table" or request.Revision~=inv.revision then return snapshot(inv,"Invalid or stale request") end
	if action=="AssignHotbar" then
		if not assignSlot(inv,request.Slot,request.Id) then return snapshot(inv,"Invalid hotbar assignment") end
		inv.revision+=1
		return snapshot(inv)
	elseif action=="SwapHotbar" then
		local a,b=request.Slot,request.Target
		local function valid(v) return type(v)=="number" and v>=1 and v<=5 and v%1==0 end
		if not valid(a) or not valid(b) then return snapshot(inv,"Invalid hotbar slot") end
		inv.hotbar[a],inv.hotbar[b]=inv.hotbar[b],inv.hotbar[a]
		publishHeld(inv)
		inv.revision+=1
		return snapshot(inv)
	elseif action=="ClearHotbar" then
		if not assignSlot(inv,request.Slot,nil) then return snapshot(inv,"Invalid hotbar slot") end
		inv.revision+=1
		return snapshot(inv)
	elseif action=="Draw" then
		if not drawHeld(inv,request.Id) then return snapshot(inv,"Cannot hold item") end
		return snapshot(inv)
	elseif action=="Holster" then
		holster(inv)
		return snapshot(inv)
	elseif action=="Inspect" then
		if not canInspect(inv,request.Id) then return snapshot(inv,"Bag unavailable") end
		inv.inspect=request.Id
		inv.revision+=1
		return snapshot(inv)
	elseif action=="CloseInspect" then
		inv.inspect=nil
		inv.revision+=1
		return snapshot(inv)
	end
	if (action=="Equip" or action=="Unequip") and (request.Slot=="Backpack" or request.Slot=="Armor" or request.Slot=="Holster" or request.Slot=="Sling") then
		local slot=request.Slot
		local old=inv.equipped[slot]
		local incoming=action=="Equip" and type(request.Id)=="string" and Items.Get(request.Id) or nil
		if action=="Equip" then
			local def=incoming and Definitions[incoming.DefinitionId]
			if not def or Containers.GetLocation(incoming.Id)~=inv.container then return snapshot(inv,"Equipment must be in personal storage") end
			-- Preserve the original backpack container contract, including legacy definitions.
			if slot=="Backpack" then
				if def.ContainerType~="StandardBackpack" then return snapshot(inv,"Invalid backpack") end
			else
				-- Compatibility with places that still have the earlier item definitions.
				local legacySlots={armor_carrier="Armor",pistol_holster="Holster",weapon_sling="Sling"}
				local expected=def.EquipmentSlot or legacySlots[incoming.DefinitionId]
				if expected~=slot then
					return snapshot(inv,"Invalid equipment: "..incoming.DefinitionId.." cannot occupy "..slot)
				end
			end
		end
		if action=="Unequip" and not old then return snapshot(inv,"Slot empty") end
		local positions=Containers.GetPositions(inv.container)
		if incoming then positions[incoming.Id]=nil end
		if old then
			local p=Containers.FindFree(inv.container,Items.Get(old),positions)
			if not p then return snapshot(inv,"No room for equipment") end
			positions[old]=p
		end
		if not Containers.Replace(inv.container,positions) then return snapshot(inv,"Invalid placement") end
		if slot=="Backpack" and old==inv.inspect then inv.inspect=nil end
		if incoming and incoming.Id==inv.inspect then inv.inspect=nil end
		inv.equipped[slot]=incoming and incoming.Id or nil
		if slot=="Holster" or slot=="Sling" then
			reconcileHeld(inv)
			refreshSidearm(inv)
		end
		player:SetAttribute("Equipment_"..slot,incoming and incoming.DefinitionId or "")
		if slot=="Backpack" then
			if incoming then Bags.Get(incoming.Id) end
			player:SetAttribute("Clothing_Backpack",incoming and incoming.DefinitionId or "")
			Bags.Attach(player.Character,inv.equipped.Backpack)
		else
			GearVisuals.Refresh(player.Character,inv.equipped)
			if slot=="Armor" and incoming then cue(inv,"ArmorEquip") end
			refreshSidearm(inv)
		end
		inv.revision+=1
		return snapshot(inv)
	end
	if action=="Equip" or action=="Unequip" then
		local slot=request.Slot
		if type(slot)~="string" or not Database.GetSlot(slot) then return snapshot(inv,"Invalid clothing slot") end
		local oldId=inv.equipped[slot]
		local oldItem=oldId and Items.Get(oldId)
		local newItem
		if action=="Equip" then
			if type(request.Id)~="string" or Containers.GetLocation(request.Id)~=inv.container then return snapshot(inv,"Item not owned") end
			newItem=Items.Get(request.Id)
			if not newItem or Definitions[newItem.DefinitionId].ClothingSlot~=slot then return snapshot(inv,"Wrong clothing slot") end
		elseif not oldItem then return snapshot(inv,"Slot is empty") end
		-- Plan the entire exchange before changing appearance or ownership.
		local positions=Containers.GetPositions(inv.container)
		if newItem then positions[newItem.Id]=nil end
		if oldItem then
			local placement=Containers.FindFree(inv.container,oldItem,positions)
			if not placement then return snapshot(inv,"No space for equipped clothing") end
			positions[oldId]=placement
		end
		inv.busy=true
		local called,applied=pcall(Clothing.ApplyItem,player,slot,newItem and newItem.DefinitionId or Database.GetSlot(slot).Fallback)
		inv.busy=false
		if not called or not applied or inventories[player]~=inv then return snapshot(inv,"Clothing change failed") end
		assert(Containers.Replace(inv.container,positions),"Equipment layout invariant failed")
		inv.equipped[slot]=newItem and newItem.Id or nil
		Bags.Attach(player.Character,inv.equipped.Backpack)
		GearVisuals.Refresh(player.Character,inv.equipped)
		refreshSidearm(inv)
		inv.revision+=1
		return snapshot(inv)
	end
	if type(request.Id)~="string" then return snapshot(inv,"Invalid item") end
	local source=Containers.GetLocation(request.Id)
	if not accessible(inv,source) then return snapshot(inv,"Invalid or stale request") end
	local id=request.Id
	local item=Items.Get(id)
	if not item then return snapshot(inv,"Missing item") end
	-- Never exchange a player's property into a test supply slot.
	if arsenal then
		if request.Container==arsenal or (action=="Merge" and type(request.Target)=="string" and Containers.GetLocation(request.Target)==arsenal) then
			return snapshot(inv,"Supply crate is withdrawal only")
		end
		if source==arsenal and action~="Move" and action~="QuickTransfer" and action~="StoreInSling" and action~="StoreInHolster" and action~="StoreInBag" then
			return snapshot(inv,"Take supplies before using them")
		end
		if source==arsenal and action=="Move" and not request.Container then return snapshot(inv,"Select personal storage") end
	end
	local affectedDest
	local function storeSidearm(dest)
		if source==arsenal and next(Containers.GetPositions(dest)) then return false end
		local ok,old=Containers.StoreSidearm(source,dest,id)
		if not ok then return false end
		if inv.ready==id or (old and inv.ready==old) then
			inv.ready=nil
			holster(inv)
		end
		affectedDest=dest
		return true
	end
	local open=inv.inspect and inspected(inv)
	local openItem=open and Items.Get(inv.inspect)
	local openHolster=openItem and Definitions[openItem.DefinitionId].ContainerType=="PistolHolster" and open
	if action=="QuickTransfer" and Definitions[item.DefinitionId].HoldType=="Pistol" and (source==inv.container or source==bagContainer(inv)) then
		if openHolster or (not open and holsterContainer(inv)) then
			action="StoreInHolster"
			request.Container=openHolster or nil
		end
	end
	if action=="ReplacePlate" then
		if not usePlate(inv,id) then return snapshot(inv,"Choose a better plate and stand still") end
		cue(inv,"ArmorInsert")
		return snapshot(inv)
	elseif action=="RemovePlate" then
		if source~=armorContainer(inv) then return snapshot(inv,"Plate is not in equipped carrier") end
		local p=Containers.FindFree(inv.container,item)
		if not p or not Containers.Transfer(source,inv.container,id,p.X,p.Y,p.Rotated) then return snapshot(inv,"No room in personal storage") end
		affectedDest=inv.container
	elseif action=="InstallPlate" then
		local dest=armorContainer(inv)
		if not dest then return snapshot(inv,"Equip an armor carrier first") end
		if source==dest then return snapshot(inv) end
		local p=Containers.FindFree(dest,item)
		if not p or not Containers.Transfer(source,dest,id,p.X,p.Y,p.Rotated) then return snapshot(inv,"Carrier full or incompatible plate") end
		affectedDest=dest
	elseif action=="RemoveFromHolster" or action=="RemoveFromSling" then
		local storage=action=="RemoveFromSling" and slingContainer(inv) or nil
		if action=="RemoveFromHolster" then storage=holsterContainer(inv) end
		if source~=storage then return snapshot(inv,"Item is not in equipped weapon storage") end
		local p=Containers.FindFree(inv.container,item)
		if not p or not Containers.Transfer(source,inv.container,id,p.X,p.Y,p.Rotated) then return snapshot(inv,"No room in personal storage") end
		affectedDest=inv.container
	elseif action=="StoreInHolster" or action=="StoreInSling" then
		local dest=action=="StoreInSling" and slingContainer(inv) or nil
		if action=="StoreInHolster" then
			dest=holsterContainer(inv)
			if request.Container then
				if request.Container~=openHolster then return snapshot(inv,"Holster unavailable") end
				dest=openHolster
			end
		end
		if not dest then return snapshot(inv,"Equip matching weapon storage first") end
		if source==dest then return snapshot(inv) end
		if action=="StoreInHolster" then
			if not storeSidearm(dest) then return snapshot(inv,"Incompatible sidearm or no room for exchange") end
		else
			local p=Containers.FindFree(dest,item)
			if not p or not Containers.Transfer(source,dest,id,p.X,p.Y,p.Rotated) then return snapshot(inv,"Weapon storage occupied or incompatible item") end
		end
		affectedDest=dest
		if inv.held==id then holster(inv) end
	elseif action=="QuickTransfer" then
		local bag,inspect=bagContainer(inv),inspected(inv)
		local destinations={}
		if source==inv.container then
			if inspect and inspect~=arsenal then table.insert(destinations,inspect) end
			if bag and bag~=inspect then table.insert(destinations,bag) end
		else
			table.insert(destinations,inv.container)
			if (source==inspect or source==holsterContainer(inv)) and bag then table.insert(destinations,bag) end
		end
		for _,dest in ipairs(destinations) do
			local p=Containers.FindFree(dest,item)
			if p and Containers.Transfer(source,dest,id,p.X,p.Y,p.Rotated) then
				affectedDest=dest
				break
			end
		end
		if not affectedDest then return snapshot(inv,"No space in transfer destination") end
	elseif action=="StoreInBag" then
		local target=request.Target
		if type(target)~="string" or Containers.GetLocation(target)~=inv.container or target==id then return snapshot(inv,"Bag not carried") end
		local dest=Bags.Get(target)
		if not dest or Definitions[item.DefinitionId].ContainerType then return snapshot(inv,"Cannot store bag inside bag") end
		if source==dest then return snapshot(inv) end
		if Definitions[Items.Get(target).DefinitionId].ContainerType=="PistolHolster" then
			if not storeSidearm(dest) then return snapshot(inv,"Incompatible sidearm or no room for exchange") end
		else
			local p=Containers.FindFree(dest,item)
			if not p then return snapshot(inv,"No space in bag") end
			if not Containers.Transfer(source,dest,id,p.X,p.Y,p.Rotated) then return snapshot(inv,"No space in bag") end
			affectedDest=dest
		end
	elseif action=="Move" then
		local dest=request.Container or source
		affectedDest=dest
		if not accessible(inv,dest) then return snapshot(inv,"Invalid destination") end
		if not Containers.Transfer(source,dest,id,request.X,request.Y,request.Rotated) then return snapshot(inv,"No space") end
	elseif action=="Split" then
		if not integer(request.Quantity) or request.Quantity>=item.Quantity then return snapshot(inv,"Invalid quantity") end
		local p=Containers.FindFree(source,item)
		if not p then return snapshot(inv,"No free space") end
		local child=Items.Split(id,request.Quantity)
		if not child then return snapshot(inv,"Cannot split") end
		local positions=Containers.GetPositions(source)
		positions[child.Id]=p
		assert(Containers.Replace(source,positions),"Split layout invariant failed")
	elseif action=="Drop" then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then return snapshot(inv,"Unavailable") end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = {player.Character,drops}
		params.RespectCanCollide = true
		local floor
		-- Spread consecutive drops across nearby free ground positions.
		local bagSize=Definitions[item.DefinitionId].ContainerType and 1.6 or .7
		for _,distance in ipairs({3,4.5,2,5.5}) do
			for _,side in ipairs({0,1.5,-1.5,3,-3}) do
				local ahead=root.Position+root.CFrame.LookVector*distance+root.CFrame.RightVector*side
				local hit=workspace:Raycast(ahead+Vector3.new(0,2,0),Vector3.new(0,-10,0),params)
				if hit and hit.Normal.Y>.6 and (hit.Position-root.Position).Magnitude<=7 then
					local blocked=false
					for _,existing in ipairs(drops:GetChildren()) do
						if existing:IsA("BasePart") then
							local delta=existing.Position-hit.Position
							local radius=existing:GetAttribute("SMDropRadius") or .7
							if math.abs(delta.Y)<2 and Vector2.new(delta.X,delta.Z).Magnitude<radius+bagSize then blocked=true;break end
						end
					end
					if not blocked then
						local sight=workspace:Raycast(root.Position,hit.Position+Vector3.new(0,.4,0)-root.Position,params)
						if not sight then floor=hit;break end
					end
				end
			end
			if floor then break end
		end
		if not floor then return snapshot(inv,"No clear ground nearby") end
		local part = Instance.new("Part")
		part.Name = Definitions[item.DefinitionId].Name
		part:SetAttribute("SMDropRadius",bagSize)
		part.Size = Vector3.new(0.8,0.35,0.8)
		part.Color = Color3.fromRGB(83,88,92)
		part.Anchored = true
		part.CanCollide = false
		part.Position = floor.Position + Vector3.new(0,0.18,0)
		local weapon=Profiles[item.DefinitionId]
		if weapon then
			local display=Instance.new("Model")
			display.Name="DroppedWeapon"
			display.Parent=part
			if require(script.Parent.ArsenalModels)(display,part,item.DefinitionId,CFrame.Angles(0,0,math.pi/2)) then part.Transparency=1 end
		end
		if Definitions[item.DefinitionId].ContainerType=="StandardBackpack" then
			local torso=player.Character:FindFirstChild("UpperTorso")
			local size=torso and torso.Size or Vector3.new(2,1.6,1)
			part.CFrame=CFrame.new(floor.Position+Vector3.new(0,.36,0))*CFrame.Angles(math.rad(90),0,0)
			Bags.MakeDrop(part,size)
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Pick up"
		prompt.KeyboardKeyCode = Enum.KeyCode.F13
		prompt.Style = Enum.ProximityPromptStyle.Custom
		prompt:SetAttribute("SMItemPrompt", true)
		prompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
		prompt.ObjectText = part.Name .. (item.Quantity > 1 and " ×" .. item.Quantity or "")
		prompt.RequiresLineOfSight = false
		prompt.MaxActivationDistance = 7
		prompt.Parent = part
		local claimed = false
		local isBag=Definitions[item.DefinitionId].ContainerType~=nil
		local positions=Containers.GetPositions(source)
		positions[id]=nil
		assert(Containers.Replace(source,positions),"Drop layout invariant failed")
		if isBag then
			worldBags[id]=part
			local inspectPrompt=Instance.new("ProximityPrompt")
			inspectPrompt.Name="InspectBag"
			inspectPrompt.Style=Enum.ProximityPromptStyle.Custom
			inspectPrompt:SetAttribute("SMItemPrompt",true)
			inspectPrompt:SetAttribute("SMInspect",true)
			inspectPrompt.ActionText="Inspect"
			inspectPrompt.ObjectText=part.Name
			inspectPrompt.KeyboardKeyCode=Enum.KeyCode.F14
			inspectPrompt.GamepadKeyCode=Enum.KeyCode.ButtonY
			inspectPrompt.RequiresLineOfSight=false
			inspectPrompt.MaxActivationDistance=7
			inspectPrompt.Exclusivity=Enum.ProximityPromptExclusivity.AlwaysShow
			inspectPrompt.Parent=part
			inspectPrompt.Triggered:Connect(function(taker)
				local viewer=inventories[taker]
				if claimed or not canUseWorld(viewer,part) then return end
				viewer.inspect=id
				viewer.revision+=1
				opened:FireClient(taker,snapshot(viewer))
			end)
		end
		part.Destroying:Connect(function()
			worldBags[id]=nil
			for _,viewer in pairs(inventories) do
				if viewer.inspect==id then viewer.inspect=nil;viewer.revision+=1 end
			end
			if not claimed then Bags.DestroyItem(id) end
		end)
		prompt.Triggered:Connect(function(taker)
			local dest = inventories[taker]
			if claimed or not canUseWorld(dest,part) then return end
			local current = Items.Get(id)
			if not current then return end
			local placement = Containers.FindFree(dest.container,current)
			if not placement then
				opened:FireClient(taker,snapshot(dest,"Not enough personal storage for this item"))
				return
			end
			local positions=Containers.GetPositions(dest.container)
			positions[id]=placement
			if not Containers.Replace(dest.container,positions) then return end
			claimed = true
			dest.revision += 1
			cue(dest,"Pickup")
			part:Destroy()
		end)
		part.Parent = drops
		cue(inv,"Drop")
		task.delay(300,function() if part.Parent then part:Destroy() end end)
	elseif action=="Merge" then
		if type(request.Target)~="string" or not accessible(inv,Containers.GetLocation(request.Target)) then return snapshot(inv,"Invalid target") end
		affectedDest=Containers.GetLocation(request.Target)
		local target,remaining=Items.Merge(request.Target,id)
		if not target then return snapshot(inv,"Cannot merge") end
		if not remaining then
			local positions=Containers.GetPositions(source)
			positions[id]=nil
			assert(Containers.Replace(source,positions),"Merge layout invariant failed")
		end
	else return snapshot(inv,"Unknown action") end
	changed(inv,source,affectedDest)
	if action=="InstallPlate" then cue(inv,"ArmorInsert") elseif action=="RemovePlate" then cue(inv,"ArmorRemove") end
	if (source==holsterContainer(inv) or source==slingContainer(inv)) and affectedDest~=source and inv.ready==id then
		inv.ready=nil
		holster(inv)
	end
	-- Remove legacy shortcuts when a pistol enters its dedicated equipment storage.
	if affectedDest and (affectedDest==holsterContainer(inv) or affectedDest==slingContainer(inv)) and source~=affectedDest then
		if inv.held==id then holster(inv) end
		reconcileHeld(inv)
	end
	refreshSidearm(inv)
	return snapshot(inv)
end
stanceRemote.OnServerEvent:Connect(function(player,id,state,pitch)
	local inv=inventories[player]
	if not inv or inv.transfer or type(id)~="string" or id~=inv.held then return end
	if state=="AimPose" then
		if inv.stance~="Aiming" or type(pitch)~="number" or pitch~=pitch or math.abs(pitch)>math.pi/2 then return end
		local now=os.clock()
		if now-(inv.lastAimPose or -math.huge)<.075 then return end
		inv.lastAimPose=now
		player:SetAttribute("SMAimPitch",pitch)
		return
	end
	if state~="LowReady" and state~="Aiming" and state~="Sprint" then return end
	local now=os.clock()
	if inv.stance==state and now-(inv.lastStance or 0)<.04 then return end
	inv.lastStance=now
	inv.stance=publishStance(inv,state)
	if inv.stance=="Sprint" and inv.reload then cancelReload(inv) end
	if inv.stance~="Aiming" then player:SetAttribute("SMAimPitch",0) end
end)
heldRemote.OnServerEvent:Connect(function(player,action,slot)
	local inv=inventories[player]
	if not inv or os.clock()<(inv.punchUntil or 0) or inv.busy or inv.transfer or type(action)~="string" then return end
	local now=os.clock()
	if now-(inv.lastHeld or 0)<.18 then return end
	inv.lastHeld=now
	reconcileHeld(inv)
	if action=="Slot" then
		if type(slot)~="number" or slot%1~=0 or slot<1 or slot>5 then return end
		local id=inv.hotbar[slot]
		if id then drawHeld(inv,id) end
	elseif action=="Sidearm" then
		local id=sidearmId(inv)
		if id then animateSidearm(inv,id) end
	elseif action=="Primary" then
		local id=primaryId(inv)
		if id then drawHeld(inv,id) end
	elseif action=="Use" and inv.held then
		local d=carriedHoldable(inv,inv.held)
		if d and d.HoldType=="ArmorPlate" then
			if usePlate(inv) then cue(inv,"ArmorInsert") end
		elseif d and Held.Use(player.Character,d.HoldType) then cue(inv,"FlashlightUse") end
	end
end)
-- Cancel held state when incapacitated or ownership changes, even while the UI is closed.
local elapsed=0
RunService.Heartbeat:Connect(function(dt)
	elapsed+=dt
	if elapsed<.1 then return end
	elapsed=0
	for _,inv in pairs(inventories) do reconcileHeld(inv);publishArmor(inv);inv.stance=publishStance(inv,inv.stance) end
end)
local function report(p,seq,status,region,dealt,absorbed,broken,finish,lag,origin,endpoint)
	local outcome={seq=seq,status=status,region=region,damage=dealt or 0,armor=absorbed or 0,
		broken=broken==true,finish=finish,rewind=lag or 0}
	if RunService:IsStudio() then
		outcome.origin=origin
		outcome.point=endpoint
		p:SetAttribute("SMShotResult",status.." "..(region or "").." "..tostring(dealt or 0))
		p:SetAttribute("SMShotSerial",(p:GetAttribute("SMShotSerial") or 0)+1)
	end
	result:FireClient(p,outcome)
end
-- Resolve reserves again at completion. A transferred stack can never be consumed remotely.
local function reserve(inv,profile,needed,commit)
	local loaded=0
	for _,kind in {profile.Ammo,profile.Magazine} do
		for _,storage in {inv.container,bagContainer(inv)} do
			local layout=Containers.GetPositions(storage)
			for id in layout do
				local item=Items.Get(id)
				if not item or item.DefinitionId~=kind then continue end
				if not commit then return true end
				local mag=kind==profile.Magazine
				local available=mag and (item.Rounds or profile.Capacity) or item.Quantity
				local take=math.min(needed-loaded,available)
				if take==available then
					layout[id]=nil
					assert(Containers.Replace(storage,layout))
					Items.Destroy(id)
				elseif mag then Items.SetRounds(id,available-take)
				else assert(Items.Consume(id,take)) end
				loaded+=take
				if loaded==needed then return loaded end
			end
		end
	end
	return commit and loaded or false
end
local rng=Random.new()
fireRemote.OnServerEvent:Connect(function(player,id,target,seq,stamp)
	local inv=inventories[player]
	if not inv then return end
	local now=os.clock()
	if now-(inv.lastFireRequest or -math.huge)<.025 then
		if RunService:IsStudio() then player:SetAttribute("SMShotResult","Throttled") end
		return
	end
	inv.lastFireRequest=now
	local function reject(reason) report(player,type(seq)=="number" and seq or 0,reason) end
	if type(seq)~="number" or seq%1~=0 or seq<1 or seq>2147483647 or seq<=(inv.sequence or 0) then return reject("Sequence") end
	inv.sequence=seq
	if type(id)~="string" or id~=inv.held or inv.busy or inv.transfer then return reject("Equipment") end
	local d=carriedHoldable(inv,id)
	local profile=d and Profiles[d.WeaponProfile]
	local char=player.Character
	local h=char and char:FindFirstChildOfClass("Humanoid")
	local root=char and char:FindFirstChild("HumanoidRootPart")
	if not profile or (d.HoldType~="Pistol" and d.HoldType~="Rifle") or not root or not h or not Held.CanDraw(char) then return reject("Unavailable") end
	local model=char:FindFirstChild("SMHeldItem")
	local muzzle=model and model:FindFirstChild("Muzzle",true)
	if not muzzle or not muzzle:IsA("Attachment") or model:GetAttribute("WeaponProfile")~=d.WeaponProfile then return reject("Model") end
	if now<(inv.readyAt or 0) then return reject("Drawing") end
	local rounds=Items.Get(id).Rounds or profile.Capacity
	if inv.reload then return reject("Reloading") end
	if target=="Reload" then
		if rounds>=profile.Capacity or inv.stance=="Sprint" then return reject("Cannot reload") end
		if not reserve(inv,profile,profile.Capacity-rounds,false) then return reject("No compatible ammo") end
		local token={id=id}
		inv.reload=token
		player:SetAttribute("SMReloadEnd",workspace:GetServerTimeNow()+profile.ReloadTime)
		task.delay(profile.ReloadTime,function()
			if inventories[player]~=inv or inv.reload~=token then return end
			cancelReload(inv)
			if player.Character==char and inv.held==id and not inv.transfer and carriedHoldable(inv,id) and Held.CanDraw(char) and inv.stance~="Sprint" then
				if inv.busy then return end
				local count=rounds+reserve(inv,profile,profile.Capacity-rounds,true)
				Items.SetRounds(id,count)
				player:SetAttribute("SMRounds",count)
				inv.revision+=1
			end
		end)
		return report(player,seq,"Reload")
	end
	if typeof(target)~="Vector3" or not (target.Magnitude<1000000) or type(stamp)~="number" or not (math.abs(workspace:GetServerTimeNow()-stamp)<1) then return reject("Invalid") end
	if inv.stance~="Aiming" or h.FloorMaterial==Enum.Material.Air then return reject("Posture") end
	local velocity=root.AssemblyLinearVelocity
	if Vector3.new(velocity.X,0,velocity.Z).Magnitude>8 or (h:GetAttribute("SMHardLandingUntil") or 0)>now then return reject("Motion") end
	if rounds<=0 then return reject("Empty") end
	local delta=target-root.Position
	if delta.Magnitude<.2 or delta.Magnitude>profile.Range+19 or delta.Unit:Dot(root.CFrame.LookVector)<.15 then return reject("Direction") end
	-- Absorb a small amount of packet jitter only when the input clock agrees.
	-- Keep debt on the server deadline so tolerance cannot stack over a burst.
	local slack=inv.lastShotStamp and stamp-inv.lastShotStamp>=profile.FireInterval-.012 and .065 or .012
	if now+slack<(inv.nextFireAt or 0) then return reject("Cadence") end
	local angle=rng:NextNumber(0,math.pi*2)
	local radius=math.tan(math.rad(profile.Spread))*delta.Magnitude*math.sqrt(rng:NextNumber())
	local basis=CFrame.lookAt(root.Position,target)
	target+=radius*(basis.RightVector*math.cos(angle)+basis.UpVector*math.sin(angle))
	local origin,endpoint,hit,rewind,torso=History.cast(player,target,stamp,muzzle,profile.Range)
	if not origin then return reject("Origin") end
	inv.lastShotStamp=stamp
	inv.nextFireAt=math.max(now,inv.nextFireAt or 0)+profile.FireInterval
	Items.SetRounds(id,rounds-1)
	player:SetAttribute("SMRounds",rounds-1)
	local dealt,absorbed,broken=0,0,false
	local victim,region,modelHit,finish
	local status=hit and "Obstruction" or "Miss"
	if hit then
		victim,region=Damage.ResolveHit(hit.Instance)
		if victim and victim.Health>0 then
			local wasDown=victim:GetAttribute("SMRagdolled")
			local remaining
			remaining,absorbed,broken=mitigateArmor(victim,region,profile.Damage,hit.Position,torso)
			dealt=Damage.ApplyFirearm(victim,remaining,region)
			status="Protected"
			if dealt>0 or absorbed>0 then
				status="Hit"
				modelHit=victim.Parent
				if victim.Health<=0 then finish="Elimination"
				elseif not wasDown and victim:GetAttribute("SMRagdolled") then finish="Down" end
			end
		end
	end
	if RunService:IsStudio() then
		player:SetAttribute("SMTestBlocker",status=="Obstruction" and hit.Instance:GetFullName() or nil)
	end
	report(player,seq,status,region,dealt,absorbed,broken,finish,rewind,origin,endpoint)
	fireRemote:FireAllClients(player,id,d.WeaponProfile,origin,endpoint,hit~=nil,hit and hit.Normal or Vector3.zero,hit and hit.Material or Enum.Material.Air,modelHit,region,dealt,absorbed,hit and hit.Instance.Name)
end)
fireRemote.Parent=RS
stanceRemote.Parent=RS
heldRemote.Parent=RS
require(script.Parent:WaitForChild("MeleeService"))(inventories)
remote.Parent=RS
if RunService:IsStudio() then require(script.Parent:WaitForChild("InventoryLab"))(inventories,snapshot,holster) end
