# Saint Mercer — Design decisions, 2026-12-15

Status: agreed design direction and provisional tuning from the developer discussion; not an implementation or launch scope. This dated decision record takes precedence over conflicting earlier design proposals on the subjects below. Exact values marked provisional are not locked.

## Core principles
- Persistent urban sandbox, organic optional roleplay, equal starting conditions ($500 and the same basic civilian starter pack). No role grants endgame gear or wealth for free. Progress is earned through gameplay.
- No scheduled weekly wipes. Preserve legitimate money, vehicles, property and progression; clean up transient world objects instead.
- Essential gameplay must function with one player online; real players enrich it. Explicit multiplayer contests require participants. Target 50 players per server.
- Free-to-play, no paid functional advantage, income multipliers, reset protection or exclusive performance upgrades.

## Property
- Affordable rental apartments have communal parking and basic personal storage; no private vaults, workbenches, production or gang HQ.
- Houses are purchased with in-game money and unlock private garages, vaults, workbenches, eligibility for an official gang HQ and potential fictional contraband gameplay. Larger houses/mansions expand functional capacity through earned wealth, not Robux. Example capacities (one or two vaults versus several, larger garages and more advanced facilities) are illustrative, not final.
- Fictional contraband concept (working name Happy Leaf) requires platform content review; renaming a real drug alone is not sufficient for compliance.
- Modest property-value-based upkeep during active play; larger properties cost more. Unpaid apartment rent restricts access without deleting belongings. No permanent confiscation of ordinary property merely for inactivity; voluntary resale for in-game money. Contested criminal enterprise control is a separate rule.
- Premium housing customization is cosmetic only.

## Businesses and organizations
- Businesses purchased with earned in-game money, not Robux. Up to four shareholders as a starting model; shared costs/profits proportional to stakes. Hybrid active management and limited passive income: stock, operating funds, supplies, price limits, staff and customer demand. Owners can personally operate stores; other players can work as cashiers or delivery drivers. NPC/system supply, staffing and simulated demand provide fallback when players are absent; no unlimited offline income.
- Player-owned and NPC-operated gun stores; same general business model proposed for clothing, convenience and mechanic shops. Essential goods remain available.
- Informal crews can play together without property. Official gangs require owned HQ; organization membership, ranks, shared storage and branding. Gang affiliation display is entirely optional. Proposed: no public overhead gang tag, internal organization interface for identification. Basic branding earnable; paid designs cosmetic.
- Legitimate civilian businesses are not subject to forced gang takeovers; contested criminal enterprises are. Capture is zone control, not capture-the-flag.
- Initial gang war balance (accepted direction; numbers subject to testing): official gangs, five eligible members per side present at initiation, initially five participants per side; five-minute warning, fifteen-minute battle, five cumulative uncontested minutes to capture; defender presence pauses progress. Failure retains existing control. Once initiated, disconnects do not cancel war; reconnect allowed. 24-hour protection after battle; limit concurrent wars. Extended organizational inactivity may release contested enterprises after advance warnings. No routine offline raids; details of inactivity and eligibility validation remain to be tuned.

## PvP and criminal enforcement
- Civilian ordinary PvP off by default; manual opt-in outside designated protected areas. Warn before designated criminal activity automatically enables combat. Active combat/pursuit prevents deactivation. No exploiting protected locations to evade legitimate enforcement.
- Separate ordinary PvP, wanted status and active pursuit. After escape and cooldown, a wanted player may disable ordinary PvP but remains subject to legitimate police enforcement; blacklist from normal jobs remains until jail sentence served.
- Proposed server-authoritative pursuit implementation: validate on-duty officer initiation against wanted status, proximity, line of sight and recent interactions; track multiple officers. Initial tuning: 20 seconds without qualifying contact/recent combat to end pursuit, then 30-second cooldown; renewed valid pursuit or combat resets/locks it. Five-minute cooldown proposal superseded. Validate thresholds and abuse resistance in multiplayer.
- Police are real players, not AI officers. On-duty vulnerability cannot be toggled off; enforcement eligibility separate from ordinary PvP. No arbitrary shootings or arrests.
- Simple in-game firearms license purchasable with earned money, without player approval; licensed permitted weapons, fictional illegal dealer alternative; ownership alone does not enable PvP. Prices/restrictions TBD.
- Server validates compulsory stops against recorded traffic violations/wanted status, searches against consent or recorded valid grounds, and arrests against recorded offenses. Log actions; phone misconduct reports; suspension/demotion/removal for abuse with appropriate review. No incentives for indiscriminate searches or kills.
- Police career starts with basic patrol vehicle, pistol and duty tools/uniform. Regular salary plus legitimate arrest bonuses based on notoriety; experience and professional conduct determine ranks, not kills. Earn money to upgrade patrol vehicle performance/handling or buy better police vehicles; purchase weapon attachments or better weapons. Advanced equipment requires both rank and earned money. No paid performance. Duty authority is responsibility, not a golden spoon.

## Onboarding and recreation
- City itself is the gathering hub; no separate social lobby or mandatory repeat spawn hub. Small newcomer tutorial spawn, later home/designated spawn options proposed.
- Distribute activities naturally: parks, arcades, waterfront fishing, car meets, restaurants/clubs and similar locations. No mandatory centralized minigame area.
- Short interactive tutorial, recognizable large phone icons for jobs/shops/activities/friends, GPS waypoints, clear interaction prompts, gradual introduction of advanced mechanics. Mobile/younger players should be able to start meaningful activity quickly; five minutes is an aspirational target, not a measured result.
- Both player-organized and automated races for motorcycles/cars. Proposed custom routes, optional entry fees/prize pools, phone notifications, designated starts and in-game rewards. Legal tracks and illegal street races with possible police intervention; exact rules and rewards TBD.

## Monetization
- Sell identity, prestige and luxury, not power. Cosmetic membership, individual clothing/weapon/vehicle cosmetics, animations/emotes, luxury interiors/furniture, organization branding, outfit presets and founder cosmetics; optional private servers remain prior design direction. No additional functional storage, production, faster vehicles, superior weapons or paid progression.
- Provisional pricing proposals: membership 299 Robux/month equivalent, individual cosmetics 25–199 Robux, luxury packs 199–599 Robux, founder pack 499 Robux. Validate platform subscription/payment requirements and demand before launch. Illustrative gross sales: 1,000 purchases at 299 = 299,000 Robux before applicable fees/conversion; not a forecast or guaranteed earnings.

## Deferred (not decided here)
Police availability and crime with zero officers; death/respawn losses; jail duration, fines and confiscated equipment; detailed salaries and economic progression; vehicle insurance, destruction, theft and recovery. Exact tutorial sequence, prices, capacities, taxes, membership rewards, legal grounds and all gameplay balance parameters remain subject to design/playtests. Do not interpret these as implemented features.
