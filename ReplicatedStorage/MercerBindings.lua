-- Shared action defaults. Slot indices are independent of keyboard legends.
local K=Enum.KeyCode
local B={
 Inventory=K.Tab, Interact=K.E, Rotate=K.R, Reload=K.R, Primary=K.One, Sidearm=K.Two,
 Quick=table.freeze({K.Three,K.Four,K.Five,K.Six,K.Seven}),
 Sprint=K.LeftShift, Crouch=K.C, Prone=K.LeftControl, Walk=K.LeftAlt, Jump=K.Space,
 Wardrobe=K.U, Light=K.L, Fire=Enum.UserInputType.MouseButton1, Aim=Enum.UserInputType.MouseButton2,
 Lab=K.I, AlternateHold=.38,
}
local digits={[K.One]="1",[K.Two]="2",[K.Three]="3",[K.Four]="4",[K.Five]="5",[K.Six]="6",[K.Seven]="7"}
function B.label(key)
 return digits[key] or (key==K.Tab and "TAB") or key.Name
end
return table.freeze(B)
