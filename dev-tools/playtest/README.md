# Saint Mercer · Proving Grounds · Playtest corrections

Team Create reported save **407** on place 133351465612805. No live publication. Studio stayed open in Edit. The connected editor initially reported 404 after stopping the existing Play session. The four animation scripts matched the 403 source baseline. The pre-edit manual checkpoint is **405**. The save tool returned 407 while the running editor's game.PlaceVersion still displayed 404. A clean reopen was not performed.

## Gameplay evidence

- [Crouch.mp4](Crouch.mp4) compares the original animation controllers on the left with the revised ones on the right. In Studio Play, equip the 9mm, crouch, aim, then hold A, D, W and S for 1.05 seconds each.
- [Impact.mp4](Impact.mp4) shows a standing jump and a 15-stud fall in the same lane from a side camera following the player. The second compression is easiest to see near the end on the left.
- Both comparisons use independent gameplay recordings, cropped and labeled at 1x. They retain elapsed time. The recorder uses variable frame intervals, so frames can repeat and action starts can differ. Do not infer game FPS from these clips. Only the four animation controllers were temporarily returned to baseline for the matched before pass. Separate captures also ran in the original session.

## Diagnosis and changes

**Crouched aim.** Forward travel sampled standing aim before mixing a full crouch cycle. Strafing reduced the crouch weight and exposed different Animator torso, neck and root poses. On top of those varying bases, acceleration lean and direction changes could move the shoulders, head and hands together. The old 9mm Animator and revolver packed controller also used separate arm paths. Crouch now fades out the standing travel layer, keeps the existing gait and foot support, and compensates pelvis orientation at the waist. The neck returns to a level reference. A bounded vertical adjustment reduces the discrepancy between idle and strafe hip height. Acceleration lean releases during crouched aim. A near-lateral direction retains its prior forward/back state. The directional source poses no longer set the sight line independently.

A fixed-camera input pass measured the largest change in head orientation relative to the character root at 6.65 degrees before and 0.04 degrees after. Head height spanned 0.294 studs before and 0.054 after. These seven-second recording windows include different amounts of idle time. A separate four-direction revolver run without recording measured 0.061 studs of travel and 0.04 degrees peak angular step over 421 samples. Measurements exclude mouse orbit. The values describe this test, not a global bound.

**Handling.** HandlingProfiles maps HoldType to existing clip families. Both pistols use the approved revolver family for core motion including prone, and share the existing draw and holster tracks. The old 9mm controller is retired in place to avoid competing tracks. The profile retains a prone reaction override. Existing model attachments and all original clips remain. Draw transitions now exclude prone and a changed item ID invalidates a pending reaction even within one handling type. No tactical lean, new rifle gameplay, model changes, new remotes or per-frame server passes. The client keeps its 180-stud observer cutoff.

**Jump and fall.** A live knee trace confirmed that the original animation reached the R15 AnimationConstraint. Much of the short jump was consumed by the arm handoff. The authored apex came late and the ledge entry skipped into a nearly held pose. New asymmetric 15-joint rise and cyclic descent tracks use seconds at 1x, with an earlier knee lift, opposing arms, flexed elbows and changing leg positions. Ledge entry bypasses takeoff. Run python -B dev-tools/playtest/flight.py from repo root to regenerate FlightMotion using the existing corrections encoder, NumPy, SciPy and zstandard.

**Landing.** LandMedium and LandHard already return toward standing. The queued Recover clips bent the knees again. On a 15-stud test the left knee went from about 86 to 36 degrees of flexion and back to 89. Removed the queue and the underlying separate Land playback. The impact blends from the evaluated flight pose. Existing impact reporting, hard-landing timer, damage and physics services remain. The updated trace showed one hard sequence and no Recover re-entry.

**Holster.** The original grid and context-menu inspection were difficult to discover. The click and transfer paths only allowed insertion into empty storage. Click a carried holster to open it or click the equipped slot to reach storage. Use Remove or Equip/Unequip there. Click a compatible carried sidearm to insert or exchange, or drag onto the holster, including its occupied grid. Shift-click and the existing quick mode also transfer. An inspected holster takes precedence for quick insertion. The old item returns to the incoming item's space if possible. The server validates both layouts before changing either ownership index, clears affected ready and drawn state, updates equipment and invalidates other viewers. A stale ground-container poll can no longer replace a newer revision.

## Checks and limits

- Tested real Studio client gameplay with both sidearms. Exercised standing aim, crouch, directional changes, prone aim, crawling, release while moving, standing again, drawing and holstering. No end-to-end matrix of every posture and speed combination.
- Walked off a five-stud platform. Repeated jumps and moving jump inputs produced four additional landing sequence increments for four jumps. Tested a ten-stud drop onto a seven-degree slope and movement on the slope. Tested interruption by moving and by ragdoll. No claim of zero foot sliding across arbitrary terrain.
- Disposable platform trials included 5, 8, 10, 15, 25 and 50 studs. Observed Touchdown at 5, Medium at 8 and 10, Hard at 15 and 25. A repeat 25 reached incapacitation and ragdoll with 24 damage. The earlier 25 run recorded damage without observing ragdoll. The server checks both measured distance and peak speed. At 50 the character entered ragdoll, took 51 damage and recovered. Damage varies with measured velocity. These are observed trials across the repair passes.
- Used the actual inventory UI to open and equip, insert, click-swap, Shift-click, drag onto occupied storage and Remove. Holster.luau passed with a drawn item, incompatible item, stale revision, equipped and carried exchanges, removal, re-equipping and identity counts. Capacity.luau rejected a full-grid removal and passed 100 swaps at full capacity. No script errors observed in the checked Play logs.
- iPhone 17 Pro Studio simulation showed the portrait holster section with and without contents and the landscape inventory. Physical touch, a second networked client, network impairment, a full 50-player load, frame-rate extremes and a complete visual regression of every gait remain unverified. No new performance guarantee.

## Reproduction

Use disposable solo Studio Play. Run Trace.client.luau with mode setup on a fresh inventory before Holster.luau. Run Capacity.luau in the server command context. For a drop use Platform.server.luau in the server context and the drop mode on the client. Slope.luau creates a temporary sloped landing in Play. Stop Play to discard fixtures. Aim mode writes QAtrace on the local player after seven seconds.

## Studio source inventory

All nine sources and open editor buffers matched the local files after CR normalization. The two ReplicatedStorage modules are new.

- StarterPlayer/StarterPlayerScripts/MotionController.client.lua — 0b83f2058c543f86d0be73cbbeaf3ae762597ec5
- StarterPlayer/StarterPlayerScripts/AnimationController.client.lua — fb6d4b86124b254340bc7efe787efe456f7016a8
- StarterPlayer/StarterPlayerScripts/WeaponAnimationController.client.lua — def16e048b437690b40d211264b5f6e724c19224
- StarterPlayer/StarterPlayerScripts/BodyLeanController.client.lua — 0fca1f19b31144940bec1085de6577ef5b267e76
- StarterPlayer/StarterPlayerScripts/InventoryController.client.lua — 076c4e886480312a50ed6693b9d0a8e2ebd3c385
- ServerScriptService/ContainerService.lua — 9476df9ab1a6a057e44edce71314291f3ff17e16
- ServerScriptService/InventoryService.server.lua — 62b0d8a1cdbb90d17e8bd449ce406c5c80ec6169
- ReplicatedStorage/HandlingProfiles.lua — 7eb7c76eaab333aea584f090a66813cfedac1108
- ReplicatedStorage/FlightMotion.lua — a6630aa0595d746be0475e3b7693540d04edc254

## Rollback

Preserve subsequent edits. Restore cloud version 405 through place version history for the original project. For source-only rollback revert this delivery commit on top of the current branch, sync the seven previous scripts and remove only HandlingProfiles and FlightMotion. The parent is 5773d72c0d3aff17ed1851719c94ce68ae8d9173. A local branch rollback/pg403-playtest and sibling Backups/playtest-403.zip preserve the earlier aa2f10e source baseline. Retest in Studio before any separate publication decision.
