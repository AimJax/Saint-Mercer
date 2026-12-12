# Saint Mercer Proving Grounds

## Publish the prepared place

1. Open [SaintMercer-ProvingGrounds.rbxl](SaintMercer-ProvingGrounds.rbxl) in Roblox Studio.
2. Choose **File → Publish As**, select **Saint Mercer - Proving Grounds** (universe **10785508270**), select its existing start place **133351465612805**, and click **Overwrite**.

Every player admitted by the experience’s Playtesters audience can use all QA facilities in a new server. The place already contains the map, character systems and utilities.

## Player controls

The Central Hub has the only enabled SpawnLocation. Its neutral pad handles initial spawning, death and character reset. The original baseplate spawn is disabled in the saved place.

Press **E** near a station or tap the native Roblox prompt. Open diagnostics with **J**, a click or a tap. The HUD persists across respawns. The QA server script runs in the designated QA universe and in local Studio playtests. It exits in other universes before binding stations or delivering the HUD.

## Maintaining the generator

To apply source changes to an existing QA map, run the complete [Generate.luau](Generate.luau) and [Verify.luau](Verify.luau) files in the Studio Edit Mode Command Bar and save the place. The generator updates the runtime and spawn settings in place. For a fresh map, run both files in an unpublished local copy containing the project’s R15 character systems. Refresh the committed place file when shipping an update.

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
| Performance | Replication marks, observer positions, staging bays and a shared physics pen. The 16/64-body stations replace the active set. Clear Load empties it. Every play session starts empty. |
| UrbanBlock | Connected sidewalks, crosswalk, four accessible buildings with roof access, alleys, public parking, street lighting and pocket park. |

## Utilities and ownership

The **QA diagnostics** button toggles a client panel with horizontal speed, world XYZ, Humanoid state, floor material, character/player/Humanoid attributes and sampled frame time/FPS. World Y is height above the world origin. The default deck elevation is 96 studs. The panel samples frames only while open.

The server checks for a living character and enforces a maximum server-measured distance of 12 studs on every activation. All station actions share a 0.5-second cooldown per player. The stress pen replaces its previous load and caps the shared total at 64 bodies. The runtime creates no QA RemoteEvents.

The `plots` table defines facility centers and footprints. Facility builders use local positions relative to those centers. Choose the grid-aligned `origin` in a clean copy before first generation. Use an empty volume spanning approximately X −780 to 780, Z −1080 to 400, and Y −25 to 105 **relative to that origin**. The tool checks liquid and solid occupancy in its two water volumes. It does not survey existing buildings for spatial overlap.

On a full rebuild the generator stages a replacement, checks ownership of every descendant of the old root and verifies the original water cells. A name conflict, user-added descendant, changed origin or conflicting water voxel stops the replacement. A successful rebuild reuses the water and replaces the owned map model. If a conflict is reported, preserve the affected content and regenerate in a clean local copy. Deleting the model alone leaves the separately stored water in Terrain.

## Verification

The Edit Mode verifier checks the neutral hub pad, competing spawn locations, the 13 facilities, all 38 travel destinations, four resettable props, water samples and station settings. Studio Play checks covered hub placement on join, death and station reset, HUD delivery, facility transfer and creating and clearing a 64-body stress load. Live multiplayer and physical mobile input can be checked after publishing by joining the same new QA server on desktop and phone.
