# Saint Mercer | Locomotion corrections and completion

[Ticket](../../docs/tickets/Locomotion-Corrections-and-Completion.md) · [Before and after at 1×](Comparison.mp4) · [New clips at 1×](Library.mp4) · [Studio inventory and raw URLs](install.csv) · [Full registry](../animations/registry.csv) · [Play measurements](report.txt)

Team Create saved **403** on Proving Grounds, place 133351465612805. Studio remains in Edit. No live publication. The [runtime commit](https://github.com/AimJax/Saint-Mercer/commit/5e6fb60febba634620c6285e7717e674ae6e6438) matched GitHub main via git ls-remote. All 27 changed script paths and classes were checked in Studio, including editor buffer equality. CR-normalized rolling source checksums matched the Git objects at origin/main. The broader baseline and repair check matched 39 sources. The inventory contains three new modules, 24 replacements and no deletions.

## Gameplay changes

**Tactical lean removed.** Deleted Q/E input handling, held-side state, touch L/R buttons, layout positions, remote actions, replicated attribute, side checks, camera offset, signed blending, procedural suppression, shoulder and shot variants and pose routing. Crouch and prone retain their shared request channel. The existing map prompt helper still moves default E/Q prompts to G. Z/X remain unchanged. All 44 tactical lean entries are preview-only and the source packs remain intact. Natural movement pitch and roll, counterrotation, head tracking and ADS remain. Checked Studio script sources and visible text for stale state references.

**Airborne motion.** The original jump started on Animator, acquired a full packed ascent in Freefall, then lost that overlay at the apex. The fallback could be at a different point on its track. A new packed trajectory owns launch, rise and descent on one clock. A ledge starts 0.47 seconds into that trajectory, skipping takeoff. Longer falls continue into a matching quiet balance loop. The arm handoff starts from the evaluated pose. Held postures keep their grip channels. Short landings use a new compression and recovery clip with movement cancellation. The original jump and fall tracks remain available underneath. Physics ragdoll takes priority.

**Moving prone.** The source idle shoulder reaches approximately 146° forward in intrinsic XYZ, while the wrist is only about −4°. A backswing can put those shoulder poses more than half a turn apart in the intended direction. Direct shortest-path interpolation to a changing target can go behind the body. The trace did not show an instantaneous 180° local wrist jump. The shoulder, elbow and rotating torso all contribute to the apparent hand turn. Both shoulders now take an intermediate forward arc for large posture changes. The transition retains its start pose through gait or direction changes, and a new stance can interrupt it. The generator maintains quaternion hemispheres across all 15 channels. Studio tests inspect local angular steps and the complete hand orientation relative to the root.

**Crawl.** The measured moving median and authored reference are **2.5 studs/s**. Each 1.12 s cycle covers 2.8 studs at 1×. Four new cycles use alternating diagonal supports, hand and foot travel targets, joint limits, torso weight transfer and a lifted return. A second leg solve addressed the dragged appearance of the first pass. The travel clock integrates measured distance. Acceleration and braking are 11 and 15 studs/s². Accepted prone immediately caps commanded speed, including on reversal. A transition frame can still carry previous physical velocity. The server supplies the speed reference and owns stance acceptance. This does not introduce new server movement enforcement. Prone jump and sprint stay suppressed. Original upright speeds, stamina rules, collider and hip height remain.

**Free-look.** Only movement or ADS requests facing. Unaimed prone turns are limited to 260°/s. At rest, free camera yaw no longer drives the body, including low-ready. The existing ADS response remains.

## Additional findings

- FootSupport changed the leg after the previous pose had been recorded. Interrupting crouch exposed the unsolved hip. The solved joint is now the next transition's starting point. The maximum prone right hip step fell from 26.15° to 6.81° in stress.csv and repeat.csv.
- In Studio, fresh unprocessed input arrived after a focus interruption without a corresponding focus restore event. InputController now reacquires input on fresh input while honoring menu, text, review and inventory guards. Held sprint is still cleared on release. Native OS focus and every overlay combination were not exhaustively reproduced.
- A downhill street edge caused an unintended prone exit. At root Y 98.9825, the clearance sphere hit the street behind the player at Y 96.24 with surface normal Y 0.987. The server now compensates for up to 0.08 studs of suspension compression over nearly horizontal ground using the current floor. The full forward/backward sweeps and headroom check remain. Eight consecutive crossings passed and the garage wall still blocked entry. Compare entries.csv with fixed.csv.
- The Studio role label could remain on LandHard during ragdoll. The diagnostic is cleared when physics takes over. Older high.csv rows show that stale label. No ragdoll or damage rules changed.

## Library audit and disposition

Reviewed the original AnimationProductionReport.md, TacticalAnimationExpansion ProductionReport.md, both manifests, previous integration registry, Studio configuration and F8 inventory. All 215 original packed sources remain accounted for. The prior jog is retained alongside generated JogV2. In total there are 73 packed gameplay roles, one live jog blend, 25 preserved published tracks, 145 preview clips and nine superseded records. F8 audition decoded 228 packed entries and loaded all 25 configured tracks with zero failures.

| New original | Disposition |
|---|---|
| JumpFlight, Touchdown | Active airborne and short landing replacements |
| FistsFall | Active packed replacement for failed legacy ID 10977562123727. Unavailable ID removed from config. Earlier FistsFall study retained for review |
| CrawlForward, CrawlBackward, CrawlLeft, CrawlRight | Active replacements at 2.5 studs/s. Old versions archived |
| LandingRoll | F8 candidate. A 1.48 s banked roll. The earlier experiment failed head clearance. Revised 90-sample box and head-sphere test measured 1.33 studs minimum head clearance, 0.007 studs nearest support gap and 0.120 studs largest vertical pivot step. See [generator results](build.txt). These are reference-rig bounds, not live collision guarantees |
| LadderMount, LadderDismount | F8 approach and top-out studies. The original report identifies ladder mount and dismount. Gameplay lacks an agreed rung and landing-edge transform |
| VehicleEnter, VehicleExit | F8 seated transfer studies. The report identifies vehicle enter and exit. No vehicle seat, door or sill contract exists in this place |

**Roll activation is intentionally withheld.** A 23-stud roof drop caused damage and hard recovery. A 27-stud drop caused damage and server ragdoll. The existing recovery lock lasts at most 0.55 s. A 1.48 s traversal would require validated forward displacement and clearance or a change in movement lock. Playing it in place, moving the root through geometry or taking joints back from ragdoll would conflict with the ticket. The roll and four traversal studies are accessible through F8 by filtering CorrectionsV2. No unrelated traversal systems or models were added.

## QA results

The comparison shows two actual Studio runs at normal speed, with source sampling around 10 and 30 fps respectively. The composite repeats frames without synthesizing motion. Compare posture and timing with the sampled data. Watch the stationary jump in the first 1.5 s, moving prone around 2–5 s, walk to prone around 6–9 s and running jump near 11 s. The build402 recording preceded the floor-reference-only server fix. The latter was retested in fixed.csv.

| Check | Result and evidence |
|---|---|
| Standing jump, apex, landing | Pass. At roughly 60 Hz, maximum root-relative left hand step fell from 28.43° to 5.33°. Maximum right elbow step fell from 32.35° to 1.27°. Windows start at Jumping and run for 1.2 s |
| Running jump, release in air, recovering to motion, ledge, high fall | Exercised. See before.csv, build402.csv, ledge.csv and high.csv. Physics handoff has larger angular changes and is excluded from ordinary-motion claims |
| Idle, walk, jog, sprint and crouch into prone, reversals, repeated interruption | Pass for observed transitions. Eight unarmed jog directions in fixed.csv and eight aimed directions in ads.csv. Largest prone left wrist steps were 0.21° and 4.06° respectively. No single-frame flip observed |
| Touch and desktop camera | Scripted desktop 360° camera orbit yielded zero body yaw at rest, unarmed and low-ready. ADS followed camera. Simulated iPhone 17 Pro touch drag measured 462° of camera yaw and zero body yaw. Checked portrait and landscape controls, prone jump rejection, stance toggles and absence of L/R. Desktop injected mouse movement did not drive locked mouse delta, so desktop orbit used a Play-only camera sweep |
| Held and item postures | Pistol and rifle, low-ready and aim, ADS crawl in all directions, jump, holster, inventory interruption, armor cues and hotbar exercised. Full combinations with every held item not run |
| Seat, stand, climb, swim, death, respawn | Observed SitDown, StandUp, Climbing, SwimBreaststroke, ragdoll and fresh healthy Running character with prone off and no tactical attribute |
| Rules, sampling, timing | Passed 25 rules, 74 live samples, gait clock and 44,415 channel checks at fixed 30/60/120 Hz. Actual gameplay sampled near 60 Hz. Item 18/18 and container 20/20. No script errors in last ordinary Play output |
| Joint representations | Live AnimationConstraint avatar. RigCheck.luau substituted Motor6D on the disposable F8 rig for 9,750 attachment-space comparisons, max error below 0.001. Full Motor6D gameplay not run |
| Not run | Two-client observer, physical phone, every terrain/contact combination, native mouse orbit end-to-end and exact footstep audio counts. Existing dedupe remains |

**Remaining visual limits.** Low hand centers in forward crawl moved a median 0.012 and 0.024 studs per frame in build402.csv, while the shin moved 0.034. The threshold includes swing and sliding, and it cannot prove a contact was planted. Turning or aiming can move limbs more. The upright collider limits prone terrain behavior. Owner review of feel remains necessary.

## Reproduction and rollback

Run python -B dev-tools/animations/build.py from the repository root with NumPy, SciPy, zstandard and the existing sibling production folders. It invokes generate.py for the 12 new clips. The standalone generator runs numerical gates without needing the source packs. Run python dev-tools/corrections/audit.py for the summary. Trace.luau runs in owner Studio Play, sampling PostSimulation into numbered PlayerGui.JointTrace values until its Done attribute is set. Concatenate numerically under the checked-in header. Joint columns are angular differences in degrees. The main comparison uses the lane starting at (−228, 100, −510), Space, 1.45 s rest, W, Ctrl after 0.65 s, release after 1.85 s, Ctrl to stand, Alt walk, W to Ctrl again, C to crouch and stand, then Shift+W and Space with mid-air release. Trial, interruption, focus and street-edge captures are retained as development evidence. For 1× review open F8 on a fresh owner client, run Showcase.luau and set the review Frame Start attribute true. The helper is absent from live gameplay.

Backup is cloud edit 398 plus Backups/corrections-398/main.zip at repository parent and the pre-change AnimationConfig snapshot. Version 389 remains an earlier rollback point. Preserve newer work before restoring 398 in place history. For source rollback revert the delivery commits against cf235378b077087b87b936ac37af8a7fdcf7b0f9, restore the 24 replaced scripts and remove only the three created modules listed in the manifest. Recheck Play before a separate publishing decision.
