local definitions = {
	Personal = {Width=8, Height=6, AllowBags=true},
	StandardBackpack = {Width=6, Height=5, AllowBags=false},
}
for _, definition in pairs(definitions) do table.freeze(definition) end
return table.freeze(definitions)
