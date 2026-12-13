-- Fictional gameplay tuning; not real-world ballistics or a FiveM configuration.
local profiles={
	pistol_9mm={Damage=26,FireInterval=60/260,Capacity=15,FireMode="Semi",ReloadStyle="Magazine",Recoil=1,CameraKick=3.5,CameraSideKick=.65,AimRecovery=.18,RaiseTime=.18,ReloadTime=1.8,Spread=1,FlashScale=1,GunshotSoundId="115411871009627",GunshotVolume=6,LocalGunshotVolume=8,GunshotBass=-6,GunshotMid=3,GunshotHigh=4,GunshotMinDistance=14,GunshotMaxDistance=240},
	revolver_heavy={Damage=62,FireInterval=60/90,Capacity=6,FireMode="Semi",ReloadStyle="Cylinder",Recoil=2.6,CameraKick=8,CameraSideKick=1.4,AimRecovery=.42,RaiseTime=.30,ReloadTime=3.0,Spread=.8,FlashScale=1.6,GunshotSoundId="77927071446947",GunshotVolume=7,LocalGunshotVolume=9,GunshotBass=-18,GunshotMid=4,GunshotHigh=5,GunshotMinDistance=18,GunshotMaxDistance=300},
}
for _,profile in pairs(profiles) do table.freeze(profile) end
return table.freeze(profiles)
