# Saint Mercer animation integration | Proving Grounds

[Version 403 corrections and current library](../corrections/README.md) supersede the historical notes below.

See the [locomotion repair and updated Play results](../locomotion/README.md) for version 398. The integration notes below describe the earlier baseline.

## Delivery and rollback

The Studio target was cloud place 133351465612805 in universe 10785508270, owned by user 4782403146. Studio reported no unsaved edits at version 384 before work. Version 389 was saved to Team Create without publishing. All 33 script sources matched the checkout by path and rolling checksum after normalizing CRLF. The QA map, models, authoring saves, Field Kit, weapon GLBs and existing AnimationConfig IDs were left in place. The cloud-only U shortcut was retained in InputController. Existing unrelated differences between Studio and Git were left alone.

[Install inventory](install.csv) pins every changed script to the verified runtime commit. The 18 creations and 15 replacements are already applied in the cloud edit. There are no deletes. For a fresh installation on the same project baseline, stop Play and save a backup first. Keep the existing hierarchy. In ascending order create the data modules, then the other modules, then server Scripts, then LocalScripts. For each row use exactly the parent, instance name and class shown. Replace the entire Source with the linked raw file. Do not create a second copy of an existing script. Leave the offline tests in this directory outside the place. Run Play and the checks below before any separate publication decision.

For rollback use cloud version 384 in place history after saving intervening work. Git baseline is 97ac3c1584efa44e080c388ba8889e60b8fb0a2d. Revert the integration commits in reverse order on a clean branch and review the diff. To reverse a manual installation, remove only the Create rows and restore the Replace rows from the pre-edit snapshot. The original cloud InputController includes the U binding missing in that Git baseline. Local backup folder is G:/Roblox/Projects/SaintMercer/Backups/integration-20261214190711. It contains local place copies, main and dev script archives and the Studio InputController. The local place copies are not exports of cloud version 384.

## Controls

| Action | Desktop | Touch |
| --- | --- | --- |
| Prone | Left Ctrl from stand or crouch, again to stand | LOW |
| Crouch | C from stand or prone, again to stand | Crouch icon |
| Lean | Hold Q left, E right. Latest press wins, release restores the other held side | Hold L or R. Lift or cancel to release |
| Sidearm and primary | Z and X | SIDE and RIFLE when equipped |
| Quick access and inventory | 1–5 and Tab | Occupied strip and bag |
| Aim and fire or use | RMB and LMB | AIM and contextual fire or use |
| Walk, sprint, jump or leave seat | Left Alt, Shift, Space | Walk, sprint and native jump |
| Flashlight | L | LIGHT |
| Pickup or map prompt, inspect bag | G, F | Prompt |

Prone uses 0.47 studs/s based on authored rates of 0.466447 forward/back and 0.484211 sideways. Sprint and jump are inhibited there. The stance and lean attributes live on the Humanoid. SMProne also sets SMCrouched for legacy guards. Stance requests use a 150 ms debounce. A rejected stand leaves the current stance intact. The server checks ground, character ownership, state, headroom and lateral clearance, and rechecks active lean and prone at up to 20 Hz. Lean above 16 studs/s is cancelled. Camera focus follows the accepted stance and lean. Retaining normal hip height and root collision prevents a new tunnel traversal mechanic. It does not supply a prone collision hull.

## Playback and selection

[Registry](registry.csv) records the source, SHA-256, role, stance, gait, priority, mask, markers, speed where defined, rate, ID or local reference, selection, trigger, status and evidence. Blank speed means no fixed stride target. The two byte-equivalent packed start and finish pairs for PackLoad and PackUnload yield 213 distinct packed motion hashes across 215 exports. This comparison excludes metadata. Original XML is retained outside Git.

| Source or disposition | Count | Interpretation |
| --- | ---: | --- |
| Original library | 142 | 151 manifest records less nine protected references |
| Expansion | 73 | 18 prone, 44 lean, 11 timing |
| Packed gameplay hooks | 126 | Selected by code, individual gameplay results vary |
| Preview | 80 | Alternatives, unsupported actions and unapproved replacements |
| Superseded | 9 | Original travel variants with selected timing corrections, still available in review |
| Existing IDs | 26 | 25 loaded, one failed. Includes eight approved and the user-adapted crouch aim |
| Review inventory | 241 | 215 exports and 26 existing IDs |

No new animation asset was uploaded. MotionData is a compact derivative of the owner's exported linear, binary-weight R15 poses. It contains quantized translations and quaternions, frame times and channel masks. No KeyframeSequence registration or Workspace import is required. The Studio archive is server-only. Clients decode selected motions lazily and share the decoded clip cache across characters. The first use of a role incurs decode cost. No claim is made of lossless conversion or of live-server approval.

Movement authority, inventory, damage, fire validation, aim pitch, recoil and ragdoll remain in the existing controllers. Each viewer evaluates nearby character poses within 180 studs using replicated posture, held state, velocity and confirmed events. MotionStack restores offsets in reverse order before Animator evaluation and applies sampled channels before procedural lean, head, remote pose, recoil and flinch. The sampler handles Motor6D and AnimationConstraint. Legacy published tracks remain the base for supported actions. A packed channel can visually override an underlying track. Server-side pose geometry does not follow client-only joint transforms. Remote phase, shot origin alignment, visible muzzle alignment and tactical hitboxes require multiplayer review.

Death and incapacitation clear the sampled layers. Seating, swim, climb and air supersede travel. Grounded posture changes and landing play over travel. Movement cancels landing recovery and stationary turns. Stance changes cancel pending lean transitions, shots and items. Confirmed hit reactions take precedence without adding stun. Actions expire at clip duration. Stance and weapon state can interrupt them before completion. DrawAttach and HolsterAttach remain server-owned with completion and two-second watchdog fallback. Rifle draw and holster are cosmetic cues around immediate inventory transfers. Revolver dedicated transfers retain the approved sidearm marker flow. The alternate revolver transfer clips are available for review.

The published crouch strafes remain at 0.9× at 4 studs/s, capped at 1.6×. The legacy crouch walk multiplier remains in the underlying config. Selected six-stud crouch movement and other packed travel use actual speed over reference speed. Packed movement shares normalized phase. Diagonal crawls interpolate two directions, while aimed diagonals use the existing Animator blend. Dominant packed contacts or Animator events own LeftFootstep and RightFootstep with a shared 120 ms guard. Crawl has no footstep cues. Walk and jog starts and stops remain review studies because the authored acceleration differs from the real controller. There is no validated LandingRoll. Existing damage and ragdoll rules remain in force for the proposed roll band.

## Review and future integration

In Studio Play as the place owner press F8. Select a row or filter by clip, category or status. Use Replay, Stop, Loop, Rotate and Reset. Equip an existing prop before opening or resetting to copy it into the local WorldModel. The rig is cloned without gameplay scripts. Brackets rehearse left and right punches, B guard and N block. Preview is 1×. The panel never grants items or sends damage. It is unavailable outside Studio or outside this QA place. Close with F8.

Future actions require an authoritative success or state signal. SMItemMotion carries the character and role from server to viewers after pickup, drop, armor changes, flashlight actions and rifle transfers. Add an approved role to the gameplay set only after implementing its real action. For timed medical or reload work use begin, completion and cancellation from the owning service. Packing needs start, loop and finish. Traversal needs measured geometry and a validated motion path. Preview markers never mutate inventory, health or ammunition. Rifle firing, new melee damage and vehicle mechanics were not introduced.

### Optional asset publication

The connected Studio Open Cloud tool accepts fields but has no animation file upload path. The existing account was used for Studio editing and ID checks only. For a creator-approved upload batch use the source column to locate the individual RBXMX files in the sibling source folders. Insert one at a time in ServerStorage, move the sequence directly into RBX_ANIMSAVES/AnimationRig after checking the rig's AnimSaves pointer, and use Animation Editor on AnimationRig to load the unique export name. Check mask, priority, loop, events and speed. Publish as a new animation under user 4782403146 with experience access. Never overwrite an approved ID. Remove only the temporary incoming sequence after upload. Do not import the packs together.

Record each returned ID with its clip name and verified creator in [uploads.csv](uploads.csv). Run `python dev-tools/animations/map_uploads.py` from the repository root. It rejects existing IDs, duplicates and mismatched declared creators. It cannot prove permissions. Sync the whole generated MotionUploads ModuleScript. F8 now tests the mapped asset for those rows. Promotion to production is a separate reviewed change after verifying ownership, load, masks, markers and multiplayer visibility. The checked-in mapping has no new IDs.

### Reproduction and verification

Run `python dev-tools/animations/build.py` with the sibling source directories, NumPy, SciPy and zstandard. It validates grouped versus individual sampled channels, names, loop, priority and timing. It emits the registry and packed modules. Run [Test.luau](Test.luau) in Studio Play client Command Bar for rule, decode and sampling checks. Open F8 on a fresh rig before running [Audition.luau](Audition.luau) in the same context. It tests the original packed exports and existing IDs, including the known missing ID. [InventoryFixture.luau](InventoryFixture.luau) is for a fresh disposable owner Play session. It equips starter storage and armor. Run its generated command in the Studio server Command Bar to set the test plate to 60, then use 2 and LMB. Stop Play to discard test inventory. For a new checkout run `python dev-tools/animations/install_manifest.py HEAD install.csv` to pin the install list to that revision.

* Studio sampled all 215 on the review rig at 0%, 50% and 99%. This checks channel assignment, not every interpolated frame or contact. Marketplace metadata and rig loads succeeded for 25 existing IDs under creator 4782403146. FistsFall ID 10977562123727 returned HTTP 404 and failed to load. Its original export is available in review. The adapted PistolAimCrouch lacks an offline original export, but ID 107787060917350 loaded in the viewport.
* Studio passed 25 rule/count checks, sampled all 126 runtime clips at three points and passed existing item 18/18 and container 20/20 checks. Final cold-spawn logs included a transient missing Waist during appearance replacement followed by successful rebinding. Earlier tests exposed stale joints, fixed by rebinding. The initial plate fixture logged an unsupported dictionary attribute, fixed and rerun using a Boolean.
* Desktop Play covered crouch, Ctrl transitions, four crawls, diagonal crawl, opposing lean holds and release, Tab, Z/X, quick slots, flashlight, walk and sprint, Space jump, climbing, seated idle and stand-up, swimming, hard landing, ragdoll and respawn. A test wall rejected the obstructed lean and a test ceiling rejected standing. A fall measured 18 studs and 7 server damage. A spare plate replaced a 60-condition plate and the old plate returned to its bag. Confirmed pistol shots were observed prone and leaning. Prone revolver aim enter, shot and exit, crouched lean revolver shot, rifle transfers and flashlight cues were traced.
* iPhone 17 Pro emulation covered landscape and portrait layout, touch prone, held lean and release on both sides, aim and jump. No physical device was tested. A 90-frame stationary single-client sample had 16.99 ms median and 18.00 ms p95 Heartbeat intervals. Synthetic 50-pose sampling of crawl plus arms measured 0.31–0.33 ms median and 0.45–0.51 ms p95 over two runs. This excludes joint writes, rendering, networking and other controllers.
* No standalone Luau lint executable was available. Studio Play exercised startup and the supplied tests. Two-client replication, 50-player load, published multiplayer, exhaustive visual inspection, packet loss, every device size, all transition phases, contact audio counts, hit regions and arbitrary obstruction cases remain unverified. Wrist and forearm clipping need review. The expansion reports five crouched rifle head proxy overlaps across two props. Crouched rifle lean arms stay in review. Do not infer hitbox accuracy from local posture. Moving-target hit registration, headshot consistency and ADS recoil remain separate work.
