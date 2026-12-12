# Saint Mercer Proving Grounds

A Studio-only QA map for the existing Saint Mercer character stack. The generator uses built-in parts, materials, Terrain, prompts and Luau. The place supplies the StarterCharacter, controllers, wardrobe and animation assets. The map never inspects or writes rig joints, so the fixtures and utilities work independently of Motor6D or AnimationConstraint.

## Install and run

1. Open the current Saint Mercer development place in Roblox Studio. Use **File → Download a Copy** (or **Save to File As** for a local place) and give the copy a distinct name such as `SaintMercer-ProvingGrounds.rbxl`. Open that file in its own Studio window. Confirm the local filename in the title bar. Use a copy with the project's custom R15 StarterCharacter, StarterPlayerScripts, ServerScriptService and ReplicatedStorage content for character integration tests.
2. Stop any playtest. Open Studio's **Command Bar** from the **Window** menu (under **View** in older layouts). In the local copy, running `print(game.PlaceId, game:GetService("RunService"):IsEdit())` should print `0 true`. The generator enforces both conditions.
3. Open [Generate.luau](Generate.luau) as plain text, copy the **entire file**, paste it into the Command Bar and execute it. The Output window reports the facilities and instance count. In Explorer, expand `Workspace → SaintMercerTestMap`.
4. Paste and run all of [Verify.luau](Verify.luau) in the same Command Bar. Expect **13 facilities, 38 travel prompts and 4 resettable props**.
5. Save the local QA file with **Ctrl+S**. Start **Play** to spawn at the hub. The facility directory faces the transfer stations. Walk up to a station and activate its prompt. Each facility has a return station on its arrival apron. Pedestrian bridges also connect the plots.
6. For an update, replace the complete source file with the repository version and repeat steps 2–5. Keep hand-built additions outside the generated root. To discard the entire installation, start again from the pre-generation local copy, which also restores the original Terrain.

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

The runtime server script and HUD template live under the map root. The server enables the QA spawn and binds stations only in Studio. It checks the activating player's character and distance, throttles repeated activations and dispatches a fixed set of actions. It creates no QA remotes. The stress pen has a shared maximum of 64 bodies.

The `plots` table defines facility centers and footprints. Facility builders use local positions relative to those centers. Choose the grid-aligned `origin` in a clean copy before first generation. Use an empty volume spanning approximately X −780 to 780, Z −1080 to 400, and Y −25 to 105 **relative to that origin**. The tool checks liquid and solid occupancy in its two water volumes. It does not survey existing buildings for spatial overlap.

On rebuild the generator stages a replacement, checks ownership of every descendant of the old root and verifies the original water cells. A name conflict, user-added descendant, changed origin or conflicting water voxel stops the replacement. A successful rebuild reuses the water and replaces the owned map model. If a conflict is reported, preserve the affected content and regenerate in a clean local copy. Deleting the model alone leaves the separately stored water in Terrain.

## Verification

Studio Edit Mode checks covered two consecutive final builds with 2,022 descendants each, arrival surfaces for all travel prompts, drop-deck heights, actual lane materials, water samples and the default load state. Separate conflict tests confirmed that a foreign child and an edited Terrain cell survived attempted regeneration.

A Studio Play session exercised the custom R15 rig, the hub-to-locomotion prompt, deep-water Swimming, HUD creation, health restoration, character reset at the hub, crate reset and the shared physics pen at 0, 16, 64 and back to 0 bodies. The existing controllers reported seven loaded clips and acquired AnimationConstraint neck and waist joints.

Manual QA remains for camera and wardrobe feel, individual obstacles and vehicle courses, lighting comparisons, a Motor6D character variant, and multi-client replication, streaming and latency. Use Studio's Server & Clients test with two clients to compare movement, wardrobe changes and load counts from different viewpoints. Frame times are observations from the current client, with no preset performance threshold.
