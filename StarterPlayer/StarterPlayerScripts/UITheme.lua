local Theme={}
Theme.Panel=Color3.fromRGB(21,25,22)
Theme.Cell=Color3.fromRGB(31,37,32)
Theme.Tile=Color3.fromRGB(53,64,54)
Theme.Button=Color3.fromRGB(37,45,38)
Theme.Active=Color3.fromRGB(112,126,85)
Theme.Line=Color3.fromRGB(125,139,115)
Theme.Text=Color3.fromRGB(214,220,208)
Theme.Muted=Color3.fromRGB(157,169,151)
Theme.Danger=Color3.fromRGB(166,77,70)
Theme.Stamina=Color3.fromRGB(169,183,144)
Theme.Health=Color3.fromRGB(190,89,79)
local paths={
Walk={{12,4,12,8},{12,8,8,13},{12,8,16,11},{12,8,12,15},{12,15,7,22},{12,15,17,22}},
Sprint={{15,5,11,12},{11,12,17,15},{17,15,12,22},{11,12,5,17},{5,17,1,17},{15,5,20,10},{20,10,23,6},{15,5,9,6},{9,6,5,10}},
Crouch={{15,8,10,13},{10,13,17,16},{17,16,11,21},{11,21,5,21},{10,13,5,16},{15,8,20,14}},
Inventory={{5,7,19,7},{19,7,19,22},{19,22,5,22},{5,22,5,7},{9,7,9,3},{9,3,15,3},{15,3,15,7},{5,14,19,14}},
Headwear={{3,12,5,6},{5,6,12,3},{12,3,19,6},{19,6,21,12},{21,12,21,17},{21,17,17,17},{17,17,17,12},{3,12,3,17},{3,17,7,17},{7,17,7,12},{3,12,21,12}},
Facewear={{2,9,5,7},{5,7,10,7},{10,7,12,10},{12,10,14,7},{14,7,19,7},{19,7,22,9},{22,9,20,15},{20,15,14,15},{14,15,12,10},{12,10,10,15},{10,15,4,15},{4,15,2,9}},
Top={{8,3,3,6},{3,6,1,12},{1,12,6,14},{6,14,6,22},{6,22,18,22},{18,22,18,14},{18,14,23,12},{23,12,21,6},{21,6,16,3},{16,3,12,7},{12,7,8,3}},
Outerwear={{8,3,3,6},{3,6,1,20},{1,20,6,20},{6,20,6,23},{6,23,18,23},{18,23,18,20},{18,20,23,20},{23,20,21,6},{21,6,16,3},{16,3,12,8},{12,8,8,3},{12,8,12,23},{8,12,10,12},{14,12,16,12}},
Bottom={{6,3,18,3},{18,3,20,22},{20,22,13,22},{13,22,12,11},{12,11,11,22},{11,22,4,22},{4,22,6,3},{6,7,18,7}},
Hands={{7,20,4,13},{4,13,3,9},{3,9,5,8},{5,8,8,12},{8,12,8,3},{8,3,11,3},{11,3,11,9},{11,9,12,2},{12,2,15,2},{15,2,15,9},{15,9,17,4},{17,4,20,5},{20,5,20,15},{20,15,16,20},{16,20,7,20}},
Footwear={{4,3,12,3},{12,3,12,12},{12,12,21,15},{21,15,22,21},{22,21,3,21},{3,21,3,13},{3,13,4,3},{3,17,21,17}},
Rotate={{4,12,5,6},{5,6,10,3},{10,3,17,4},{17,4,21,10},{21,10,20,17},{20,17,14,21},{14,21,7,20},{7,20,4,16},{4,12,1,7},{4,12,10,10}},
Utility={{4,5,20,5},{4,12,20,12},{4,19,20,19}},
Close={{5,5,19,19},{19,5,5,19}}
}
function Theme.Icon(button,name)
	button.Text=""
	local existing=button:FindFirstChild("SMIcon")
	if existing then existing:Destroy() end
	local holder=Instance.new("Frame")
	holder.Name="SMIcon"
	holder.BackgroundTransparency=1
	holder.AnchorPoint=Vector2.new(.5,.5)
	holder.Position=UDim2.fromScale(.5,.5)
	holder.Size=UDim2.fromScale(.72,.72)
	holder.Parent=button
	local aspect=Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio=1
	aspect.Parent=holder
	for _,p in ipairs(paths[name] or paths.Utility) do
		local dx,dy=p[3]-p[1],p[4]-p[2]
		local line=Instance.new("Frame")
		line.BorderSizePixel=0
		line.BackgroundColor3=Theme.Text
		line.AnchorPoint=Vector2.new(.5,.5)
		line.Position=UDim2.fromScale((p[1]+p[3])/48,(p[2]+p[4])/48)
		line.Size=UDim2.fromScale(math.sqrt(dx*dx+dy*dy)/24,.075)
		line.Rotation=math.deg(math.atan2(dy,dx))
		line.ZIndex=button.ZIndex+1
		line.Parent=holder
	end
	if name=="Walk" or name=="Sprint" or name=="Crouch" then
		local head=Instance.new("Frame")
		head.Size=UDim2.fromScale(.19,.19)
		head.Position=UDim2.fromScale(name=="Walk" and .5 or .68,name=="Crouch" and .17 or .07)
		head.AnchorPoint=Vector2.new(.5,.5)
		head.BackgroundColor3=Theme.Text
		head.BorderSizePixel=0
		head.ZIndex=button.ZIndex+1
		head.Parent=holder
		local corner=Instance.new("UICorner")
		corner.CornerRadius=UDim.new(1,0)
		corner.Parent=head
	end
	return holder
end
return table.freeze(Theme)
