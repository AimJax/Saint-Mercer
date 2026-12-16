-- Inject into PlayerGui as a LocalScript during Studio touch simulation.
if not game.RunService:IsStudio() then return end
local p=game.Players.LocalPlayer
local i=require(p.PlayerScripts.InputController)
local h=p.Character.Humanoid
local res={}
for _,name in {"ToggleCrouch","ToggleProne"} do
 i[name]() task.wait(1.15)
 local b=p.PlayerGui:FindFirstChild("Sprint",true)
 local was={h:GetAttribute("SMCrouched"),h:GetAttribute("SMProne"),b and b.Visible,i.IsTouch()}
 game.RunService:BindToRenderStep("MobileWalk",Enum.RenderPriority.Character.Value-1,function() h:Move(Vector3.new(0,0,-1),false) end)
 i.SetMobileSprint(true) task.wait(.95)
 local _,held=i.GetGait()
 table.insert(res,{was,h:GetAttribute("SMCrouched"),h:GetAttribute("SMProne"),h.WalkSpeed,held,h.MoveDirection.Magnitude})
 i.SetMobileSprint(false) game.RunService:UnbindFromRenderStep("MobileWalk") task.wait(.8)
end
p:SetAttribute("QATouch",game.HttpService:JSONEncode(res))
