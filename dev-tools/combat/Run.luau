-- Run from Studio Edit with the two acceptance scripts installed.
assert(game.PlaceId==133351465612805 and game.RunService:IsStudio())
return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2,"MercerAcceptance")
