-- HoldType selects the family. Keys reference the original archive, without copying clips.
local sidearm=table.freeze({
	Core="Revolver", Draw="PistolDraw", Holster="PistolHolster",
	Reaction="Revolver", ProneReactions=table.freeze({pistol_9mm="Pistol"}),
})
return table.freeze({Pistol=sidearm, Rifle=table.freeze({Core="Rifle",Reaction="Rifle",ProneReactions=table.freeze({})})})
