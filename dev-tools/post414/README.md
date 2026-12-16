# Proving Grounds · post-414 movement corrections

Saved as Team Create cloud version 417. No live publication. The baseline is 414 at 658238aba2095965844d2df60c282bff50850de7. The newer ticket commit 036e028 remains in history. The ten Studio scripts matched the staged source checksums after CR removal, with EditorSource equal to Source.

## Changes and findings

- Version 414 solved shoulder convergence by iterating from a moving tip to the nearest point on a laterally offset camera ray. A close wall could put the point level with the hands, so a small movement produced a large side turn. The new presentation solver projects the offset onto a plane at least 15 studs forward, accounts for the tip offset analytically and bounds shoulder yaw. Only the parallax adjustment and implausible jumps have rate limits. At very short distances the visible model favors a natural posture. The real camera sample for firing, server origin, cover guard and authoritative trajectory checks are unchanged.
- The aim layer recalculated on every simulation step. Studio produced roughly four simulation updates per displayed frame in the test viewport. Repeated camera values erased motion information. One presentation ray now runs after camera and body yaw each displayed frame during ADS and blend-out. Simulation uses that snapshot, preserves the existing joint stack and applies bounded compensation for sustained vertical travel. Compensation is disabled during the local recoil impulse. Sudden stops and depth changes can still leave brief offsets.
- Comparing 407 and 414 showed no replacement of the crouch clips or waist leveling formula. The latter only countered 72 percent of vertical travel, capped at .085 studs. That left a measurable height difference at direction changes. The shoulder layer writes the arms, not the neck. No single new 414 change was proven to cause the reported return of the bob. Client pose and server reconstruction now share full pelvic compensation capped at .235 studs. No new locomotion data.
- The old server check treated a failed forward or rear prone entry sweep as a command to stand. Entry and overhead validation now remain separate from movement. The client tests projected travel and rotation with a shared slope-aware sweep, permits tangent travel and retreat, and stops blocked momentum. The server removes inward velocity and can restore a nearby still-valid pose. The root collider stays in place. Existing incapacitation and unsupported-state rules remain.
- Crouch and crawl took priority over sprint speed. The mobile sprint button was also hidden in prone. A shared movement intent now requests an explicit rise, with stamina, transition, cooldown, reload and clearance checks. Speed remains low until server approval. Prone rises ramp into ordinary acceleration. Each frame checks actual held input, with no queued auto-sprint. Manual crouch resets sprint. Stationary Shift or a blocked rise no longer clears ADS just because the key is down.
- Server damage, ammunition, recoil, marker and armor rules, handling profiles, tactical lean removal and the existing lab remain in place. No rifle gameplay, models or published assets changed.

## Captures and test data

Pistol.mp4 and Revolver.mp4 show 414 on the left and the correction on the right. Sprint.mp4 compares both low starts. Tracking.mp4 isolates 414's original WeaponFireController against the updated controller in the same standing scene. Studio recordings are silent, cropped, displayed at 1× and stopped at the shorter take. The timing of the inputs differs slightly between takes. The viewport rendered at about 15 FPS. Encoding at 30 FPS does not add motion detail.

| Studio measurement | 414 | Updated |
|---|---:|---:|
| 9mm standing wall peak axis separation | 89.56° | 11.23° |
| Revolver standing wall peak | 86.79° | 11.46° |
| 9mm crouched wall peak | 86.05° | 10.75° |
| Revolver crouched wall peak | 86.08° | 10.83° |
| Eight-direction head height range relative to root, both | .133 studs | .004 studs |
| W + Shift from crouch / prone | 6 / 2.5 studs/s | 22 / 22 studs/s |
| Controlled pan p95 frame-to-frame change in relative angle | 1.875° | 1.453° |
| Controlled pan p95 absolute pitch separation | 3.843° | 2.549° |

The controlled pan had 105 displayed samples per take. Statistics use the Euclidean norm of relative pitch and yaw differences, in degrees. Axis separation includes intentional parallax and is not hit accuracy. The first sweep in each full route abruptly hands off to and from the ordinary camera. Its peak includes that cut. Use the continuous Camera.luau comparison to evaluate tracking. Joints.luau measured peak local shoulder steps of .325° on both sides during the final crouch sample and a zero neck rotation step. During the standing wall approach, lateral movement and retreat the corresponding peaks were 7.95°, 7.95° and 9.54°. These are joint transforms, not world-space model direction.

- Both sidearms stayed prone at contact. In a corner test the prone avatar stopped, retreated diagonally and remained prone. A separate 8° ramp crawl gained .595 studs over 4.23 studs of horizontal travel. Both crouch and prone stayed low against a low test ceiling. Releasing sprint before removing it did not initiate a delayed rise.
- Phone simulation reported touch input and 750 × 381. Both lower starts exposed Sprint and reached 22 via the real mobile input module from a LocalScript. An earlier command-context call failed to drive the gameplay latch. This successful test injected a held state and movement, without a physical finger or joystick gesture.
- In Play the pistol target went 100 → 74 → 74 → 48. The revolver target went 100 → 38 → 38 → 0. The middle shot struck physical cover, with marker serial unchanged. Reload restored 15 and 6. A separate close-wall shot returned obstruction and zero damage. Tab opened the existing inventory. No new end-to-end trade or holster swap suite.
- TwoClient.json records 15 hits from 15 scripted requests on two Studio clients. Four absorptions of 20.8 were followed by one break with 16.8 absorbed. Prone head contact registered 65. One elimination, respawn, moving shots and simultaneous exchange were observed. Final health was 87 and 48. This uses the existing scripted test, not a human match.
- Timing.luau exercised the presentation math at 15, 30, 60, 120 and 240 simulated Hz and checked repeated samples for consistency. About 4.0–4.6 microseconds per call in this short math loop, excluding raycasts and broader runtime. No physical phone, high-FPS visual run, 50-player load test, new high-latency run, audio mix review, exhaustive geometry or full ragdoll regression. No runtime errors appeared in the checked final Play logs.

## Reproduction

Use an isolated Play session. Equip and draw either sidearm, press M and clear the dummy with G. Aim and run Probe.luau on the client. Reset with _G.resetMetrics() and collect _G.metrics() around each segment. Run Camera.luau for the separate progressive pan. Trace.luau is an optional first-pass trace. For movement, crouch and circle through D, WD, W, WA, A, AS, S and SD, then reverse and stop. Stand, run Barrier.luau on the Play server and walk forward into the temporary wall. Strafe, crouch, retreat, go prone and approach again. Stop Play to discard the fixture. Joints.luau returns left shoulder, right shoulder and neck sample count, p95 and peak from _G.finishJoint(). Mobile.client.luau runs in PlayerGui in a disposable touch simulation. Launch the pair using ../combat/Run.luau in Edit.

Runs.json keys baseline414 and heavy414 are the original takes. pistol2 and heavyFinal are the corrected ones. pan414 and panNew contain elapsed milliseconds and camera-space pitch/yaw in millidegrees. Sprint results use the same movement code as the final build. Unused placeholder fields waist and displacement are not measurements. Head ranges spanning multiple postures include the transition.

## Studio inventory

- `ReplicatedStorage/CrawlConfig.lua` · ModuleScript
- `ServerScriptService/CrouchService.server.lua` · Script
- `StarterPlayer/StarterPlayerScripts/MovementController.client.lua` · LocalScript
- `StarterPlayer/StarterPlayerScripts/MobileControls.client.lua` · LocalScript
- `StarterPlayer/StarterPlayerScripts/InputController.lua` · ModuleScript
- `StarterPlayer/StarterPlayerScripts/WeaponController.client.lua` · LocalScript
- `StarterPlayer/StarterPlayerScripts/MotionController.client.lua` · LocalScript
- `ServerScriptService/CombatHistory.lua` · ModuleScript
- `ReplicatedStorage/CombatGeometry.lua` · ModuleScript
- `StarterPlayer/StarterPlayerScripts/WeaponFireController.client.lua` · LocalScript

## Rollback

Restore Proving Grounds version 414 as a new saved edit and revert this delivery commit on main. Preserve later unrelated changes. Local rollback/post414 points to 658238a. The verified Git archive Backups/post414.zip has SHA-256 8561C6A276624A4D8EC6F70B8B720395BFD832BCEC36D22350F975C7A29DDE2A. The archive contains repository files, not the cloud world.
