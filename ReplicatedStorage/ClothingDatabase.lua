local ClothingDatabase = {}

ClothingDatabase.Slots = {
	Top = {
		Property = "Shirt",
		Starter = "starter_top",
		Fallback = "base_top",
	},
	Bottom = {
		Property = "Pants",
		Starter = "starter_bottom",
		Fallback = "base_bottom",
	},
}

ClothingDatabase.Items = {
	starter_top = {
		Name = "White Button-Up (Test)",
		Slot = "Top",
		AssetId = 1804747,
	},
	base_top = {
		Name = "Base Shirt (Test)",
		Slot = "Top",
		AssetId = 1804747,
		BaseOnly = true,
	},
	starter_bottom = {
		Name = "Denim Shorts (Test)",
		Slot = "Bottom",
		AssetId = 382537950,
	},
	alternate_bottom = {
		Name = "Black Jeans (Test)",
		Slot = "Bottom",
		AssetId = 398633812,
	},
	base_bottom = {
		Name = "Base Shorts (Test)",
		Slot = "Bottom",
		AssetId = 382537950,
		BaseOnly = true,
	},
}

function ClothingDatabase.GetItem(itemId)
	return ClothingDatabase.Items[itemId]
end

function ClothingDatabase.GetSlot(slotName)
	return ClothingDatabase.Slots[slotName]
end

return ClothingDatabase
