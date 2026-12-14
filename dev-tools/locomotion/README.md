# Saint Mercer | Locomotion review

[Version 403 corrections and current library](../corrections/README.md) supersede the historical notes below.

[Ticket](../../docs/tickets/Locomotion-Transition-Overhaul.md) · [1× comparison](Comparison.mp4) · [Studio scripts and pinned raw URLs](install.csv) · [Measurements](results.csv) · [Clip registry](../animations/registry.csv)

Proving Grounds place 133351465612805, Team Create save **398**. No live publication. Runtime commit [33f5e50](https://github.com/AimJax/Saint-Mercer/commit/33f5e50d44cfc438b6b5532caacf1adbf26c0fb5) was pushed to main and checked with git ls-remote. After stopping Play, 36 Studio sources across the previous integration and this repair matched local files by path and rolling checksum with CR removed. The manifest covers 15 replacements, 3 new modules and 1 restoration from the existing baseline. No equipment models, game assets, damage logic, weapon statistics or gameplay speed settings were changed.

## What changed

- Jog start and stop studies were already preview-only. Discrete packed selection covered a separately advancing Animator, gait selection followed command speed, and planted clips ran while translating. GaitBlend now tracks measured horizontal speed with hysteresis and an interruptible support clock. Walk and sprint use different phase offsets. The underlying track changes under full jog coverage. The approved idle-to-walk track still starts from rest with its configured fade and speed filter.
- The original jog had short, high steps and poor contact at 14 studs/s. The new jog is authored in jog.py from foot trajectories, measured R15 leg lengths and a two-bone solve under a rotating pelvis. Shoulders counterrotate and the opposite arm drives forward. The 145 samples cover a 0.72 s cycle at 14 studs/s, with 116 ms of level support per foot. Revised recovery knots and a smooth reach limit removed a secondary dip seen in the first pass.
- Moving crouch keeps stepping through deceleration. FootSupport applies bounded two-bone corrections near the floor. One development pass held an incoming walk anchor until the knee ran out of reach, giving 0.42 studs of drift. The final version avoids acquiring that anchor as jog weight rises. Walk and sprint loops are unchanged. Floor height is estimated from the humanoid. Stairs, slopes and moving platforms can still produce slip.
- Lean clips formerly took the legs and competed with body lean. Signed easing through neutral now drives waist, neck and camera from the accepted side. Posture height is interpolated. Server obstruction checks and normal collider remain in place. Visual limbs may extend beyond that collider.
- Aimed strafes share cadence and mirrored support offsets. Smoothing lateral weight reduced a 0.31 stud pelvis jump during direction changes to 0.073 in armsFinal.csv. Travel respects held-arm masks. MotionStack restores bases before Animator evaluation. Ownership changes carry a decaying difference from the last evaluated pose.
- Reversal now brakes through zero and turns with a bounded signed yaw. A short phase memory prevented a knee jump of about 63 degrees on rapid restart. The largest knee step across the repeated stress run was 24.36 degrees. Further fixes separated incompatible crawl direction fields, bridged ascent release and removed a base frame between landing and recovery. Interrupted prone now follows the live target from the previous pose while Animator regains weight. Peak root-relative pelvis movement in the prone stress run fell from 0.239 to 0.147 studs/frame.
- After a Studio reconnect version 397 had an older InventoryService missing its item cue. The entire controller waited for that remote, leaving moving characters in idle (missingEvent.csv). Restored the exact previously verified repository source and made optional action listeners late-bind without blocking travel. Item cues and locomotion both ran again.
- 27 automatic choices moved to preview, including original jog, gait changes, stationary turns, crouch entry/exit and lean changes. The registry now has 99 packed hooks, one generated jog, 107 previews, nine superseded entries, 25 preserved tracks and one blocked ID. Original source assets retained.

## Evidence and limits

Comparison.mp4 shows two direct Studio Play recordings at normal speed on the same flat route. The original capture sampled about 10 fps, the revision about 30 fps. The composite repeats original frames and does not synthesize in-between poses. Compare foot placement and posture rather than apparent frame smoothness. The captures are separate runs with small timing differences. Around 0–1.7 s watch jog and release, 1.9–4.9 s walk through jog to sprint, 5–7.2 s crouch and rise, then downshift and lean. In side view the original legs became nearly stationary through crouch entry. The revision takes shorter steps as speed drops. Front and gameplay views were also inspected during iteration.

The following are 95th percentile horizontal world-space foot-center displacements in studs per adjacent sample, about 60 Hz. Both samples must be below 96.465 on this lane. This near-floor proxy includes parts of swing and misses some angled contacts. Counts differ. It is not a guarantee of zero slip.

| Window | Original | Delivery |
|---|---:|---:|
| Jog start | 0.308 | 0.190 |
| Jog | 0.290 | 0.049 |
| Jog stop | 0.296 | 0.051 |
| Walk | 0.070 | 0.070 |
| Walk to jog | 0.316 | 0.142 |
| Jog to sprint | 0.397 | 0.150 |
| Sprint to crouch | 0.254 | 0.092 |
| Crouch to sprint | 0.458 | 0.181 |

Maximum sampled waist roll step during lean switches fell from 7.76° to 1.93°. Six full-weight jog support windows in delivery.csv had at most 0.0004 studs horizontal departure from the first sample. Transition drift remains measurable. Several knee maxima increased as the legs continued stepping. Jog-stop median near-floor displacement increased from 0.011 to 0.032 despite a smaller tail. These measurements cannot establish subjective approval.

## Play matrix

Pass means the listed behavior was observed across development runs. Some cases were sampled separately. This is not exhaustive coverage of the Cartesian product.

| Case | Result | Evidence |
|---|---|---|
| Idle, walk, jog, sprint, releases, both directions between adjacent gaits | Pass | old.csv and delivery.csv, comparison |
| Direct walk/sprint, sprint from rest, rapid toggles and reversals | Pass | Shift with walk selected, edgeFinal.csv, repeated keyboard runs |
| Eight directions at walk, jog, sprint and crouch | Pass | Final Play counted eight distinct rounded MoveDirection pairs at each target 7, 14, 22 and 6 |
| Stand and each gait into crouch and back | Pass with residual drift | edgeFinal.csv and delivery.csv, accepted speed 6 with Shift held |
| Stand/crouch to prone, crawl, stop and diagonal switches, partial exits | Pass | edgeFinal.csv and posture.csv. All four crawl roles. Median moving crawl 0.47 studs/s matches authored travel. No speed rebalance recommended without a design change |
| Pistol low-ready and aim, stationary/moving, standing and crouched eight-way travel, lean swaps | Pass | armsFinal.csv, 800 aiming frames. Also exercised prone aim and lateral movement |
| Rifle draw, low-ready, sprint and crouched aim | Partial | Fixture and keyboard runs. All weapon variants and every posture permutation were not retested |
| Left/right overlap, moving aim/lean, blocked lean, inventory and text focus | Pass | Garage wall at x 238 rejected right and accepted left. Tab and text focus each cleared lean |
| Window focus loss and return | Inconclusive | Injected movement resumed once without custom keys. Fresh Play accepted full sequence. Native focus return was not isolated |
| Jump, fall, soft and hard landing, recovery, climb, swim, sit, stand, death and respawn | Pass | LandSoft and RecoverSoft in edgeFinal.csv. Observed LandHard after drop, Climbing, SwimBreaststroke, SitDown, StandUp, ragdoll flag and fresh Running state |
| Touch | Partial | Simulated iPhone 17 Pro portrait and landscape crouch, lean hold/release, portrait prone toggle. Physical phone and multi-touch not run |
| Fixed time steps | Pass for clock | Test.luau at 30/60/120 Hz. Actual rendering tested near 60 Hz only |
| Networked observer, two clients, terrain extremes, every interruption, exhaustive audio deduplication | Not run | Single-client Studio. Shared step claim retained and 251/251 footstep library loaded |
| Regression checks | Pass except legacy asset | 25 rules, 100 packed samples including jog, 18/18 item and 20/20 container checks. F8 audition sampled 216 clips and loaded 25 tracks. Existing_FistsFall 10977562123727 was unavailable. No runtime errors seen in last ordinary Play output |

## Reproduction and rollback

From repository root run python dev-tools/locomotion/jog.py with NumPy, SciPy and zstandard. The generator checks loop closure, support travel and packing bounds. The full dev-tools/animations/build.py also reads the unchanged sibling OriginalAnimationLibrary and TacticalAnimationExpansion folders. Run analyze.py and audit.py in this directory for command-aligned windows and phase-based support checks. The files pass2.csv, final.csv and retest.csv are development iterations. Use delivery.csv for build 398.

In owner Studio Play use Trace.luau on the client at flat lane (-228, 99.24, -510) facing negative Z. Hold W for 1.2 s, release for 0.5 s, toggle Alt and hold W, toggle Alt after 1.05 s, hold Shift after 0.95 s, press C after 0.9 s and again after 1.15 s. Release Shift after 0.84 s, toggle Alt after 0.56 s, release W after 0.75 s. Overlap Q and E then release E and Q. Set Done on PlayerGui.GaitTrace and concatenate numbered values numerically beneath the CSV header. Record.luau is an optional Play-only pose replay helper used during capture troubleshooting. No test harness is installed in gameplay.

Cloud rollback point is 389. The local pre-change Git archive is Backups/locomotion-389/main.zip in the project workspace. Preserve newer work first. Restore the prior edit from history without publishing, or revert the repair commits on a new branch against 36b0e84808fcc7dd815a9977b3e1aeb07b09e900 and restore only the affected sources, removing the three new modules. Confirm InventoryService still contains SMItemMotion. Verify in Play before any separate publication decision.
