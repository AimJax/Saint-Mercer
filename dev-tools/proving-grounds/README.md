# Saint Mercer Proving Grounds

The Command Bar installer builds all 13 facilities in a new local QA copy. On an existing QA map it updates the utility scripts, spawn defaults and station prompts in place. The place supplies its character controllers, wardrobe and animation assets.

## Apply to the published QA place

1. Open **Saint Mercer - Proving Grounds** from its restricted experience in Studio. Stop Play and open **Window → Command Bar**. Run `print(game.GameId, game.PlaceId)`. Confirm universe **10785508270** and start place **133351465612805**.
2. Open [Generate.luau](Generate.luau) as **Raw**, copy the entire file, paste it into the Edit Mode Command Bar and execute it. Expect **Updated QA utilities in place**. In the published QA universe the installer requires an existing generator-owned map and always selects the in-place update.
3. Run the complete [Verify.luau](Verify.luau) file the same way. Expect **13 facilities, 38 travel prompts and 4 resettable props**. Resolve any failed assertion before publishing.
4. In the same QA place window, choose **File → Publish to Roblox**. Keep the current restricted Playtesters access. Join a **new server** through the Roblox app. Already-running servers continue to use the previous scripts until they close or restart.

## Local installation and full regeneration

Open the local `SaintMercer-ProvingGrounds.rbxl` in Studio. For a new map, open an unpublished local copy of the development place containing the R15 character systems. Stop Play, run the two complete files above, save with **Ctrl+S**, and press **Play**. An existing local map uses the same in-place update as the cloud QA place.

For an intentional full geometry rebuild in a local copy, run `workspace.SaintMercerTestMap:SetAttribute("RebuildGeometryOnce", true)` in the Edit Mode Command Bar, then run the complete generator and verifier. A successful rebuild consumes the flag. After a failed check, cancel the request with `workspace.SaintMercerTestMap:SetAttribute("RebuildGeometryOnce", nil)` before attempting an in-place upgrade. Keep custom content outside the generated subtrees.

## Authorization and controls

| Session | Access |
| --- | --- |
| Local Studio (universe 0), or Studio in the QA universe | All Studio test players, including simulated multiplayer IDs |
| Live QA universe 10785508270 | The server checks the numeric UserId at setup and again for every station activation |
| Every other universe, including Saint Mercer production 10784711469 | Runtime exits before spawn setup, station binding, stress setup or HUD delivery |

| Authorized Roblox account | Verified UserId |
| --- | ---: |
| [AimJaxXx](https://www.roblox.com/users/4782403146/profile) | 4782403146 |
| [AbsolutelyYes11](https://www.roblox.com/users/7764728278/profile) | 7764728278 |
| [Ice_meng27](https://www.roblox.com/users/4079078796/profile) | 4079078796 |

Roblox's username API and Studio's forward and reverse player lookups agreed on all three IDs. Runtime authorization uses the server's embedded numeric allowlist. Experience access still controls who can join. A Playtester outside the allowlist can enter if admitted by Roblox but receives no QA HUD or station privileges.

In enabled sessions the server activates the hub pad and disables the original low Workspace spawn for the duration of the session. It assigns each authorized player's RespawnLocation before waiting for PlayerGui, handles already-present characters and checks every new character's placement. In Edit Mode the QA pad and prompts are dormant.

Press **E** near a station on desktop or tap the native Roblox prompt on a touch device. Toggle **QA diagnostics** by tapping the button, clicking with a free cursor or pressing **J** when the camera captures the mouse. The button has a 148 × 48 target inside the safe area. The HUD persists across respawns.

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

The server checks authorization, a living character and a maximum server-measured distance of 12 studs on every activation. All station actions share a 0.5-second cooldown per player. The stress pen replaces its previous load and caps the shared total at 64 bodies. The runtime creates no QA RemoteEvents.

The `plots` table defines facility centers and footprints. Facility builders use local positions relative to those centers. Choose the grid-aligned `origin` in a clean copy before first generation. Use an empty volume spanning approximately X −780 to 780, Z −1080 to 400, and Y −25 to 105 **relative to that origin**. The tool checks liquid and solid occupancy in its two water volumes. It does not survey existing buildings for spatial overlap.

On a full rebuild the generator stages a replacement, checks ownership of every descendant of the old root and verifies the original water cells. A name conflict, user-added descendant, changed origin or conflicting water voxel stops the replacement. A successful rebuild reuses the water and replaces the owned map model. If a conflict is reported, preserve the affected content and regenerate in a clean local copy. Deleting the model alone leaves the separately stored water in Terrain.

## Verification and live acceptance

Verify.luau exercises all three live tester IDs, unknown IDs, Studio test IDs, and denials for production and unrelated universes. It checks dormant prompt and spawn defaults, travel destinations, drop heights, floor materials and water samples.

Studio testing covered initial join, death, character reset, facility transfer and return, healing, prop reset, the 0 → 16 → 64 → 0 stress sequence and the desktop J shortcut. The iPhone 17 Pro simulator selected touch input and showed the diagnostics panel within the portrait safe area. The place uses Sensor orientation. A separate local copy exercised full geometry regeneration and the server runtime with simulated live authorization inputs.

After publishing, have two approved accounts join the same fresh restricted server. Have both transfer, die and reset independently. Confirm they return to the hub and retain one HUD. Use a physical phone to tap a station and toggle diagnostics. Have one tester create 64 stress bodies and the other replace them with 16 and clear them. Confirm both clients see the same count. If a current Playtester outside the allowlist is available, verify they receive no HUD and activating a station has no effect. Keep the experience restricted throughout.
