# Saint Mercer · Mercer City combat QA

Cloud 407 and Git 219a5a6a712e71ec8a8632071d7eb26028c602fd are the runtime baseline. The design-only change cddd6c1 remains intact. This is the Proving Grounds ruleset. City permissions, safe zones and economy remain separate future work.

## Findings and implementation

- The former additive layer adjusted pitch but left sideways error and shoulder-camera offset uncorrected. In one stationary sample the client muzzle and server replica diverged by over two studs. The rendered pose now uses forward kinematics, the center viewport ray and a common shoulder pivot. The server derives an origin from the equipped model and its own pose, checks the segment from torso to origin and takes the nearest obstruction. The reticle uses the full viewport. Mobile controls retain safe insets.
- The old ray ended .25 studs beyond the reported surface, included invisible roots and could classify unmapped descendants as torso. Native queries filter cosmetic hits. Player regions use oriented boxes sized to body parts with analytic intersections. No new physical body colliders. Tests used R15. Some R6 part names are recognized but the animation and attachment paths depend on R15.
- History uses at most six samples per player at up to 20 Hz while someone aims. Rewind uses the nearest sample with a ping-dependent cap of 180 ms. Displacement and ragdoll changes gate selection. Map blockers stay current. The server reconstructs local posture layers from shared clips. Previously a transition could start when the server first observed the player, long after the pose changed. The server now timestamps the change. Remote observers also retain a stationary server-confirmed prone pose through uncertain floor readings. This addresses a possible mismatch, though the original intermittent client miss lacked floor telemetry. Blends, flinches, stride phase, streaming and latency can still produce differences. Outlines show current parts. The line shows the server ray.
- Local sound, camera impulse, flash and pose start on input. Acknowledgment does not replay them. The camera completes its impulse across ADS changes. A release and re-entry test retained 3.5 degrees of pitch change from 28.15 to 31.65. This is a single sample. No click-to-photon or frame percentile claim.
- Server results own health, armor condition, one-time break and elimination. Positive receipts drive the central marker, with sequence suppression, one reusable indicator and two interruptible sound voices. The isolated panel preview awards no hit. Existing particles and spatial audio remain. Down is supported for a validated nonlethal ragdoll transition. Current firearm damage normally kills directly. No new down threshold.
- Server checks include held item, model, posture, state, finite data, time, sequence, direction, range, ammunition, request throttling and cadence. No client-supplied damage, origin or victim. A modified client can still automate aim or suppress local recoil. These checks do not prove human input.
- The existing sidearm handling family remains shared. Per-item capacities are 15 and 6 with 1.8 and 3 second reloads. Empty input requests reload. Holstering, transfer, incapacitation or sprint interruption cancel it. A canceled reload retained 11 rounds on redraw. A completed one went from 7 to 15. Reserves remain unlimited in QA. Reload uses a lowered pose and distinct click patterns. No new magazine or cylinder animation.
- Base damage remains 26 and 62 with 300 studs of range. Region factors remain 2.5 head, 1 upper torso, .85 lower torso, .5 arms and .65 legs. Front plates absorb up to 80 percent of upper torso damage, limited by remaining condition. No falloff or time-to-kill rebalance. No rifle gameplay, leaning, mesh replacement or changes to archived clips.

## Two-player acceptance with your brother

Start a two-client Studio server. Both players open Tab, equip a holster, insert a sidearm, draw with Z, hold right mouse to aim, click once per shot and reload with R. Touch uses AIM, FIRE and R. Press M or LAB on both clients for the shared Studio deck. G clears the dummy. M returns to the previous location.

| Key | Function |
|---|---|
| H | Stationary or 4, 8 and 14 studs/s |
| N | 12, 30, 65 or 110 studs |
| K | Stand, crouch or prone |
| B | Toggle physical cover |
| U / G | Rebuild or clear dummy |
| V / P | Visible body outlines or server trace |
| Y | Cycle six cue previews below the panel |

1. Alternate roles at each stripe. Compare health with the receipt. Repeat while strafing, moving together and rapidly changing C and Left Ctrl. Check the first visible region including arms crossing the torso.
2. Add cover near the origin. A camera view around cover alone must not cause damage. Confirm unchanged health and no success cue.
3. Equip a carrier, backpack and plate on the second client. Face each other. Check absorption, a single break and a subsequent unprotected hit. Repeat with other regions.
4. Release and immediately re-enter ADS after firing. Interrupt a reload by holstering. Exchange both items and verify independent counts.
5. Repeat after respawn and exchange shots simultaneously. Compare both logs under network simulation, then restore settings. Flag repeated feedback, damage on rejection, wrong first region and any hit through a wall.

## Reproduction and evidence

Run Run.luau in Studio Edit to launch the opt-in pair. Two Studio clients use real inventory, stance and result remotes with scripted target selection. The harness resets health between groups and clears spawn protection. Only the explicit MercerAcceptance argument enables the pair. Validation.luau requires ADS in a disposable Play session. Stop afterward because it consumes sequence IDs. Benchmark.luau runs on a Play server with an R15 player.

Gameplay.mp4 compares Studio input at 1× with a fixed camera tracking a cloned target. The left side temporarily restored the 407 gameplay sources with the lab interface disabled. Both runs hit the torso in all three postures. Standing camera-to-model axis separation was 10.74° before and 5.04° after. Camera offset requires parallax, so this angle alone does not measure target error. The comparison isolates presentation and cannot establish a hit-rate improvement.

TwoClient.json recorded 11 of 11 including four 20.8-point absorptions, one final 16.8-point break, an unprotected crouch hit, a prone head hit and one elimination. Moving.json recorded 14 of 15 with a remote standing-height head during prone. Both sides registered arms in the exchange. Retest.json recorded a prone head hit and one unexplained obstruction on the original lane. The final harness isolates the lane on an empty deck and logs blocker names. Earlier harness runs used different camera and floor fixtures. Speeds are client observations and can differ across replicas.

Deck.json recorded 15 hits on 15 scripted shots, including a .06-stud prone head-center difference, a moving target, moving shooter and both moving at 4 studs/s. The simultaneous exchange produced two arm hits of 13 each. Final health was 87 and 48. This controlled run is not a general accuracy guarantee. The previous lane obstruction remains unidentified.

- Manual-input lab sequence at 30 studs returned upper torso 26, cover obstruction 0 (Workspace.MercerTestDeck.Cover), moving upper torso 26. An earlier simulated 80 ms each way plus 15 ms jitter run returned three arm contacts in 217–245 ms before the dummy gained history. No final high-latency pair run.
- Validation returned Equipment, Invalid, Invalid, Invalid, Direction, Obstruction and Sequence. Only the valid obstructed request consumed a round (12 to 11). This covers wrong item, NaN, damage payload, stale time, reverse direction, accepted shot and replay. No exhaustive adversarial, packet loss or sustained load test.
- Geometry-only synthetic benchmark, 60 iterations. Fifty poses took 1.876 ms median and 3.418 ms p95. One candidate cast averaged within each batch took .241 ms median and .403 ms p95. Excludes replication, physics, real players and much of the game loop. No 50-client performance guarantee.
- Feedback.mp4 shows the Studio preview at normal speed with reconstructed audio from the same two built-in sounds, levels and playback rates. Studio capture was silent. The preview includes Hit, Armor, Break, Head, Down and Elimination. It is not a recording of live mix latency. Device simulation reported touch enabled at 750 by 381 and showed reload and aim controls. The 3D viewport was dark during that capture. Touch combat and physical devices remain unverified. No claim of full weapon, distance, rapid transition or device coverage.

## Delivery and rollback

Saved to Roblox Team Create cloud version 414 without publishing. All 18 Studio sources matched staged script checksums with CR removed and EditorSource matched Source. To undo the whole update, restore Proving Grounds version 407 in version history as a new saved edit and revert the combat delivery commit on main. Preserve intervening unrelated work if restoring selectively. Local rollback branch rollback/pvp407 points to 219a5a6. The local archive Backups/pvp407.zip has SHA-256 3F48C8E66248D49E5C439F79935578FF08404525B6856A05CF025592047939E3.

## Studio source inventory

- `ReplicatedStorage/CombatGeometry.lua`
- `ReplicatedStorage/WeaponDefinitions.lua`
- `ServerScriptService/CombatHistory.lua`
- `ServerScriptService/CrouchService.server.lua`
- `ServerScriptService/DamageService.lua`
- `ServerScriptService/InventoryService.server.lua`
- `ServerScriptService/ItemService.lua`
- `ServerScriptService/MercerAcceptance.server.lua`
- `ServerScriptService/MercerLab.server.lua`
- `StarterPlayer/StarterPlayerScripts/CameraController.client.lua`
- `StarterPlayer/StarterPlayerScripts/CombatFeedback.lua`
- `StarterPlayer/StarterPlayerScripts/MercerAcceptance.client.lua`
- `StarterPlayer/StarterPlayerScripts/MercerLabUI.client.lua`
- `StarterPlayer/StarterPlayerScripts/MobileHUDLayout.lua`
- `StarterPlayer/StarterPlayerScripts/MotionController.client.lua`
- `StarterPlayer/StarterPlayerScripts/WeaponController.client.lua`
- `StarterPlayer/StarterPlayerScripts/WeaponFireController.client.lua`
- `StarterPlayer/StarterPlayerScripts/WeaponState.lua`
