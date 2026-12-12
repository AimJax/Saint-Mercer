# Saint Mercer Proving Grounds

## Update the QA place

Open the current **Saint Mercer - Proving Grounds** cloud place (universe **10785508270**, place **133351465612805**) in Studio Edit mode. Sync the footstep modules in ReplicatedStorage and StarterPlayerScripts and the server relay from this QA branch. Run [Generate.luau](Generate.luau) and [Verify.luau](Verify.luau) in the Command Bar, then publish the verified QA place. The generator updates the owned runtime and crowd controls in place.

## Player controls

The Central Hub has the only enabled SpawnLocation. Its neutral pad handles initial spawning, death and character reset. The original baseplate spawn is disabled in the saved place.

Press **E** near a station or tap the native Roblox prompt. Open diagnostics with **J**, a click or a tap. The HUD persists across respawns. The QA server script runs in the designated QA universe and in local Studio playtests. It exits in other universes before binding stations or delivering the HUD.

## Maintaining the generator

To apply source changes to an existing QA map, run the complete [Generate.luau](Generate.luau) and [Verify.luau](Verify.luau) files in the Studio Edit Mode Command Bar and save the place. The generator updates the runtime and spawn settings in place. For a fresh map, run both files in an unpublished local copy containing the project’s R15 character systems.

For a full local geometry rebuild, set `workspace.SaintMercerTestMap:SetAttribute("RebuildGeometryOnce", true)` in the Command Bar, then run the generator and verifier. A successful rebuild consumes the flag. Clear it with `workspace.SaintMercerTestMap:SetAttribute("RebuildGeometryOnce", nil)` to cancel a pending rebuild.

## Facility guide

| Facility | Fixtures and use |
| --- | --- |
| CentralHub | Facility directory, twelve transfers, spawn, reset, heal and future utility bay. |
| Locomotion | Four measured tracks with five-stud ticks, acceleration/braking areas, circle, figure eight, hairpin, zigzag and collision corridors. Use the project's Left Alt walk toggle and Shift sprint. |
| SurfaceLab | Eighteen 160-stud solid lanes, abrupt transitions and a separate Terrain-water trough. The gravel fixture uses actual Pebble material and exposes `SurfaceId = "Gravel"`. Roblox Studio has no material named Gravel. |
| Traversal | 0.5–12 stud podiums in half-stud increments, different stair profiles, six graded ramps, four gap widths, fences, railings, ledges and rooftop trusses. |
| Falling | Seven marked drop decks spanning 5–100 studs above the flat apron. Use the lift prompts to reach them. The sloped and stepped landing fixtures shorten the effective drop. |
| CameraLab | Confined halls, low ceilings, door lintels, thin and transparent obstructions, a pass-through grille, dense pillars, a stairwell and an open camera court. |
| AppearanceStudio | White, grey and dark inspection bays, warm/cool lamps, scale bars, viewing marks and a clear wardrobe floor. Use the existing U wardrobe control. |
| Aquatic | Terrain water above a shallow shelf, a sloping bed and a 24-stud deep end. Includes a submerged tunnel, ladders, a dive platform and abrupt entry. |
| Interaction | Apartment and office rooms, shop, warehouse, garage, exterior stairs, furniture and crates. Reset Props returns four movable crates to their original transforms and clears their velocities. |
| Combat | Melee and dummy marks, four range distances, cover, observation stairs, indoor fixtures and a future target rail. Fixtures contain no combat scripts. |
| Vehicles | 752-stud arterial and drag strip, slalom, skidpad, figure eight, city junctions, parking, grades, banked bend, uneven dirt circuit, workshop, drive-through bay and impact wall. |
| Performance | Crowd staging grid and benchmark controls, plus the original 16/64-body physics pen and Clear Load station. Both workloads start empty. |
| UrbanBlock | Connected sidewalks, crosswalk, four accessible buildings with roof access, alleys, public parking, street lighting and pocket park. |

## Utilities and ownership

The **QA diagnostics** button toggles a client panel with horizontal speed, world XYZ, Humanoid state, floor material, character/player/Humanoid attributes and sampled frame time/FPS. World Y is height above the world origin. The default deck elevation is 96 studs. The panel samples frames only while open.

The server checks for a living character and enforces a maximum server-measured distance of 12 studs on every activation. All station actions share a 0.5-second cooldown per player. The stress pen replaces its previous load and caps the shared total at 64 bodies. The runtime creates no QA RemoteEvents.

The `plots` table defines facility centers and footprints. Facility builders use local positions relative to those centers. Choose the grid-aligned `origin` in a clean copy before first generation. Use an empty volume spanning approximately X −780 to 780, Z −1080 to 400, and Y −25 to 105 **relative to that origin**. The tool checks liquid and solid occupancy in its two water volumes. It does not survey existing buildings for spatial overlap.

On a full rebuild the generator stages a replacement, checks ownership of every descendant of the old root and verifies the original water cells. A name conflict, user-added descendant, changed origin or conflicting water voxel stops the replacement. A successful rebuild reuses the water and replaces the owned map model. If a conflict is reported, preserve the affected content and regenerate in a clean local copy. Deleting the model alone leaves the separately stored water in Terrain.

## Crowd benchmark

At Performance, select **0, 10, 25, 50, 75 or 100 NPCs**, then **Idle**, **Active** or **Mixed**. Each population replaces the previous one. **0 NPCs** removes all rigs immediately. Pose, spatial footstep audio and NPC-to-NPC collision switches operate independently. The original physics pen has separate controls. The HUD shows the active/requested counts and switches.

The server clones the actual StarterCharacter, removes character scripts, dresses the rigs in the starter outfit and plays the published clips. Active rigs follow deterministic loops at 7, 14 and 22 studs/s. Mixed adds idle rigs and periodic jumps. Clients layer optional neck and waist offsets onto streamed rigs. NPCs keep world contact with crowd collisions off.

For comparable runs, use the same device, graphics settings, camera framing and viewport. Clear the physics pen, select the scenario and wait for the requested count. Stand at **Start 30s run** facing the crowd. Activate the native prompt (E or tap). A start resets formation and movement phase for all observers. Each connected client excludes the first five seconds and measures the following 30. A configuration change cancels an active run. Run again at the same station after completion.

The existing diagnostics panel updates at most twice per second and shows current FPS, recent frame statistics, memory, server Heartbeat, crowd settings and benchmark time. Each observer prints a compact **SMQA** report to client Output / Developer Console at completion. Studio also exposes the report on the HUD’s LastBenchmark attribute. The average is frames divided by total sampled seconds. The 1% low is the reciprocal of the mean of the slowest 1% of frame times (rounded up). P99 uses nearest rank. Only complete frames inside the measurement window count. The sample limit is 32,768 per 30 seconds; an overflow marks the run invalid. Memory and the recent mean server Heartbeat interval are end-of-run snapshots. Unavailable values display as n/a. Studio client and server memory may cover the same process.

Walk and sprint markers drive the production client receiver path across concrete, grass, wood planks and pebble lanes. Reports count simulated NPC requests and outcomes. Pool and remote voice gauges include every user of the shared client pool. “Unavailable” means no loaded voice was available among the eligible samples, including contention. Memory and audio counters cover the measurement window.

For a crowded run, move into the formation during warm-up. Compare the same position with audio off. Use **Start 10m run** for a five-second warm-up and 600 seconds of sampling. Select **0 NPCs**, then restore the population to exercise cleanup and rebinding. These crowds simulate client playback; they do not send NPC events through the network relay. Real 50-player network scalability needs a separate multiplayer test with real connections. The previously observed 239–240 FPS may be capped and is not a controlled comparison.

### Historical Studio results with placeholder audio

One local client, 1309 × 346 viewport, automatic graphics, observer at the start station facing the crowd, empty physics pen. Host hardware included an i7-4770K and RTX 2060 SUPER. Each result excludes the 5-second warm-up. For the mixed runs, all three switches were on and all 50 rig roots were in the camera frustum at completion.

| Population | Frames | Avg FPS | 1% low FPS | Avg ms | P99 ms | Client/server MB | Heartbeat ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Empty | 1800 | 60.0 | 46.0 | 16.67 | 19.51 | 2804.8 / 2804.8 | 16.6 |
| 50 mixed, run 1 | 1796 | 59.9 | 36.6 | 16.69 | 22.42 | 2859.7 / 2859.5 | 16.7 |
| 50 mixed, run 2 | 1799 | 60.0 | 41.5 | 16.67 | 22.48 | 2865.8 / 2865.7 | 16.7 |

The roughly 60 FPS Studio baseline leaves the 100 FPS release target unverified. For device comparisons, record resolution, graphics quality, frame-rate limit and device alongside the printed report.

## Verification

The Edit Mode verifier checks the neutral hub pad, competing spawn locations, the 13 facilities, all 38 travel destinations, four resettable props, water samples and station settings. Studio Play checks covered hub placement on join, death and station reset, HUD delivery, facility transfer and creating and clearing a 64-body stress load. Live multiplayer and physical mobile input can be checked after publishing by joining the same new QA server on desktop and phone.
