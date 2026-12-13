local State={}
local current="Holstered"
function State.Get() return current end
function State.Set(value) current=value end
function State.IsAiming() return current=="Aiming" end
return State
