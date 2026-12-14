local run=game:GetService("RunService")
if not run:IsStudio() or game.PlaceId~=133351465612805 then return end
local rs=game:GetService("ReplicatedStorage")
local review=Instance.new("RemoteFunction")
review.Name="SMReview"
review.OnServerInvoke=function(p,name)
	if p.UserId~=game.CreatorId or type(name)~="string" then return end
	return require(game.ServerStorage:WaitForChild("AnimationArchive"))[name]
end
review.Parent=rs
