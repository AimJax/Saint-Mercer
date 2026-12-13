local ClothingDatabase = require(script.Parent:WaitForChild("ClothingDatabase"))
local definitions = {
	water_bottle = {Name = "Water Bottle", Category = "Consumable", Width = 1, Height = 2, Weight = 0.5, MaxStack = 1, MaxCondition = 100},
	bandage = {Name = "Bandage", Category = "Medical", Width = 1, Height = 1, Weight = 0.05, MaxStack = 5, MaxCondition = 100},
	medkit = {Name = "Medkit", Category = "Medical", Width = 2, Height = 2, Weight = 0.8, MaxStack = 1, MaxCondition = 100},
	flashlight = {Name = "Flashlight", HoldType = "Flashlight", Category = "Utility", Width = 1, Height = 2, Weight = 0.3, MaxStack = 1, MaxCondition = 100},
	backpack = {Name = "Backpack", Category = "Container", EquipmentSlot = "Backpack", ContainerType = "StandardBackpack", Width = 3, Height = 4, Weight = 0.9, MaxStack = 1, MaxCondition = 100},
	armor_carrier = {Name = "Basic Armor Carrier", EquipmentSlot = "Armor", ContainerType = "PlateCarrier", Category = "Equipment", Width = 3, Height = 3, Weight = 1.2, MaxStack = 1, MaxCondition = 100},
	pistol_holster = {Name = "Pistol Holster", Category = "Equipment", EquipmentSlot = "Holster", ContainerType = "PistolHolster", Width = 1, Height = 2, Weight = 0.25, MaxStack = 1, MaxCondition = 100},
	weapon_sling = {Name = "Weapon Sling", Category = "Equipment", EquipmentSlot = "Sling", ContainerType = "RifleSling", Width = 1, Height = 2, Weight = 0.2, MaxStack = 1, MaxCondition = 100},
	armor_plate = {Name = "Armor Plate", HoldType = "ArmorPlate", PlateType = "Standard", ProtectionRating = 1, Category = "Armor", Width = 2, Height = 2, Weight = 2.5, MaxStack = 1, MaxCondition = 100},
	test_rifle = {Name = "Test Rifle", HoldType = "Rifle", Category = "Weapon", Width = 4, Height = 2, Weight = 3.2, MaxStack = 1, MaxCondition = 100},
	pistol_9mm = {Name = "9mm Pistol", HoldType = "Pistol", WeaponProfile = "pistol_9mm", Category = "Weapon", Width = 2, Height = 1, Weight = 0.8, MaxStack = 1, MaxCondition = 100},
	revolver_heavy = {Name = "Heavy Revolver", HoldType = "Pistol", WeaponProfile = "revolver_heavy", Category = "Weapon", Width = 2, Height = 1, Weight = 1.3, MaxStack = 1, MaxCondition = 100},
	test_magazine = {Name = "Test Magazine", Category = "Magazine", Width = 1, Height = 2, Weight = 0.12, MaxStack = 1, MaxCondition = 100},
	test_ammunition = {Name = "Test Ammunition", Category = "Ammunition", Width = 1, Height = 1, Weight = 0.012, MaxStack = 120, MaxCondition = 100},
}
-- Wearable definitions use the same IDs as the appearance database.
for id, clothing in pairs(ClothingDatabase.Items) do
	if not clothing.BaseOnly then
		definitions[id] = {Name = clothing.Name, Category = "Clothing", ClothingSlot = clothing.Slot,
			Width = 2, Height = 2, Weight = clothing.Slot == "Bottom" and 0.45 or 0.25,
			MaxStack = 1, MaxCondition = 100}
	end
end
for id, definition in pairs(definitions) do
	assert(type(id) == "string" and type(definition.Name) == "string" and type(definition.Category) == "string")
	assert(definition.Width >= 1 and definition.Width % 1 == 0 and definition.Height >= 1 and definition.Height % 1 == 0)
	assert(definition.Weight >= 0 and definition.MaxStack >= 1 and definition.MaxStack % 1 == 0 and definition.MaxCondition > 0)
	definitions[id] = table.freeze(definition)
end
return table.freeze(definitions)
