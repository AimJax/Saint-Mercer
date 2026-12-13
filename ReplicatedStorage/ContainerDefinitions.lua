local definitions = {
	Personal = {Width=8, Height=6, AllowBags=true},
	StandardBackpack = {Width=6, Height=5, AllowBags=false},
	PistolHolster = {Width=2, Height=1, AllowBags=false, HoldType="Pistol"},
}
for _, definition in pairs(definitions) do table.freeze(definition) end
return table.freeze(definitions)
