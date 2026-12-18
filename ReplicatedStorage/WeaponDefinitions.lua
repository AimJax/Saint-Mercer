-- Provisional gameplay tuning. Spread is the radius in degrees, range in studs.
local profiles={}
local function weapon(id,asset,name,kind,width,kg,ammo,mag,capacity,mode,rpm,damage,range,spread,reload,raise,lower,kick,side,recovery,pitch,flash)
	local heavy=damage>=40
	profiles[id]=table.freeze({
		Asset=asset,Name=name,HoldType=kind,Width=width,Height=kind=="Pistol" and 1 or 2,Weight=kg,
		Ammo=ammo,Magazine=mag,Capacity=capacity,FireMode=mode,FireInterval=60/rpm,
		Damage=damage,Range=range,Spread=spread,ReloadTime=reload,RaiseTime=raise,LowerTime=lower,
		ReloadStyle=mag and "Magazine" or (ammo=="ammo_shell" and "Tube" or "Cylinder"),
		Recoil=kick/3.5,CameraKick=kick,CameraSideKick=side,AimRecovery=recovery,FlashScale=flash,
		GunshotSoundId=heavy and "131041188077623" or "118675605596984",Pitch=pitch,
		GunshotVolume=heavy and 2.9 or 2.4,LocalGunshotVolume=heavy and 3.6 or 3,
		GunshotBass=heavy and 4 or 3,GunshotMid=2,GunshotHigh=kind=="Rifle" and 2 or 1,
		GunshotMinDistance=heavy and 18 or 14,GunshotMaxDistance=math.clamp(range,170,320),
	})
end
weapon("pistol_9mm","service","Metro 9mm","Pistol",2,.8,"ammo_9","mag_metro",15,"Semi",260,26,300,.16,1.8,.18,.14,3.5,.65,.18,1,1)
weapon("revolver_heavy","wheel","Canyon Revolver","Pistol",2,1.3,"ammo_44",nil,6,"Semi",90,62,300,.13,3,.30,.21,8,1.4,.42,1,1.6)
weapon("backup","backup","Pocket Compact","Pistol",2,.55,"ammo_9","mag_pocket",8,"Semi",310,22,165,.33,1.52,.12,.10,4,.78,.19,1.17,.78)
weapon("duty","duty","Patrol Duty","Pistol",2,1.05,"ammo_9","mag_duty",18,"Semi",275,25,270,.14,2.05,.23,.18,3,.58,.17,.94,1.05)
weapon("budget","budget","Yard Sidearm","Pistol",2,.89,"ammo_45","mag_yard",7,"Semi",195,35,190,.29,2.15,.20,.16,5.3,1,.28,.83,1.2)
weapon("premium","premium","Crown .45","Pistol",2,1.18,"ammo_45","mag_crown",10,"Semi",210,32,280,.11,1.96,.26,.19,4.7,.77,.24,.89,1.15)
weapon("test_rifle","civic","Broadway Carbine","Rifle",4,3.2,"test_ammunition","test_magazine",20,"Semi",320,34,430,.09,2.32,.32,.24,3.3,.51,.16,.78,1.3)
weapon("patrol","patrol","Pier Carbine","Rifle",4,3.6,"test_ammunition","mag_pier",30,"Auto",600,25,360,.24,2.7,.37,.29,2.9,.67,.2,.86,1.25)
weapon("heavy","heavy","Granite Rifle","Rifle",4,4.7,"ammo_308","mag_granite",10,"Semi",138,56,540,.055,3.15,.48,.36,7.2,1.12,.39,.88,1.55)
weapon("field","field","Orchard Slug","Rifle",4,3.45,"ammo_shell",nil,5,"Pump",68,72,150,.42,3.8,.35,.27,9,1.3,.5,.77,1.7)
weapon("compact","compact","Alley SMG","Rifle",3,2.25,"ammo_9","mag_alley",25,"Auto",750,17,180,.45,2.1,.24,.18,1.95,.55,.14,1.09,.88)
weapon("salvage","salvage","Switchyard Rifle","Rifle",4,3.1,"ammo_308","mag_switch",5,"Semi",108,59,355,.21,2.5,.29,.22,8.2,1.5,.44,1.11,1.5)
return table.freeze(profiles)
