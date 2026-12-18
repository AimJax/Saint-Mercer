-- Seconds from the beginning of each swing. Contact is also the pose apex.
return table.freeze({
	Chain={
		{Damage=6,Cost=3,Contact=.18,Recovery=.39},
		{Damage=8,Cost=4,Contact=.20,Recovery=.44},
		{Damage=10,Cost=5,Contact=.26,Recovery=.68},
	},
	Window=.075,Buffer=.18,Grace=.32,Ready=1.65,Rest=.5,
	Reach=3.85,Arc=.64,Height=2.1,BlockArc=.42,Chip=.20,
	BlockCost=8,GuardStep=.25,
	Regen=table.freeze({Idle=25,Walk=22,Jog=18,Combat=22,Seated=10}),
	SprintDrain=8,
	Walk=6,GuardSpeed=4.6,StrikeSpeed=3.5,
	Sounds={Hit="rbxassetid://121292694068239",Block="rbxassetid://102200248317954",Miss="rbxassetid://9113837381"},
})
