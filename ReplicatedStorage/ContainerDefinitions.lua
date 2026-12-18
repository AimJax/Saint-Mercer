local definitions = {
	Arsenal = {Width=8, Height=15, AllowBags=true},
	Personal = {Width=8, Height=6, AllowBags=true},
	StandardBackpack = {Width=6, Height=5, AllowBags=false},
	PlateCarrier = {Width=2, Height=2, AllowBags=false, PlateType="Standard"},
	AdvancedPlateCarrier = {Width=4, Height=2, AllowBags=false, PlateType="Standard"},
	RifleSling = {Width=4, Height=2, AllowBags=false, HoldType="Rifle"},
	PistolHolster = {Width=2, Height=1, AllowBags=false, HoldType="Pistol"},
}
for _, definition in pairs(definitions) do table.freeze(definition) end
return table.freeze(definitions)
