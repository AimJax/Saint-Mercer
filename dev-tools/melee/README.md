# Saint Mercer | Unarmed combat • Proving Grounds 431

Roblox returned TeamCreate save 431. No live publish. The open editor reported PlaceVersion 424 before saving. The active After Hours sources matched the requested Git baseline 3fe39c4, including the inventory and motion controllers. Version 428 was left in history. A restore was not exercised.

## Controls and test access

Empty hands enable left click to strike and held right click to guard. WASD moves relative to the camera. Shift leaves stance after recovery. On touch, tap HIT or hold GUARD. B enters and leaves the Studio-only deck in Proving Grounds. From left to right the lanes are Target, Guard, Footwork and Spar. Inspect the player's SMFightTrace and humanoid SMStamina, SMGuard and SMMeleeDamage. Run the two-client fixture with StudioTestService:ExecuteMultiplayerTestAsync(2,"MeleePair").

## Findings and implementation

AfterHoursView kept yaw in a closure through close. Each new open now sets yaw to zero before the existing build and orbit. Dragging to either side gave opposite headings. Equipping a holster increased Builds from one to two while preserving heading. Two more opens increased the count to three and four and each started directly front-facing.

The live rig is R15 with AnimationConstraints. AimForward and AimBackward sampled alternating root and waist yaw. Neither carried a neck correction, and the upper-body weapon masks left the accumulated heading in place. During standing ADS MotionController offsets 96% of composed head yaw in the neck mount space before additive camera tracking. The 9mm head yaw range relative to the root dropped from 19.14° forward and 25.13° backward to roughly 1.01° and 1.22°. The revolver and test rifle gave comparable results. Checked idle, forward, reverse and both strafes. The rifle supports aiming. The existing live fire path accepts pistols only.

Custom parametric R15 poses use the existing motion stack with blended split stance, breathing, guard, left jab, right cross, left finishing hook, recoil from impact and recovery. Existing authored travel clips and support logic drive the feet in motion. No new animation IDs. Initial visual review led to a narrower guard and revised elbow and shoulder rotation. Impact audio reuses the project's dirt landing 121292694068239, carpet step 102200248317954 and cloth 9113837381 for hit, block and miss respectively. All three loaded. These are repurposed sounds. Dedicated punch recordings and a listening pass on physical devices remain open.

## MeleeConfig

| Strike | HP | Stamina | Contact | Total |
|---|---:|---:|---:|---:|
| Jab | 12 | 8 | 180 ms | 390 ms |
| Cross | 15 | 10 | 200 ms | 440 ms |
| Hook | 21 | 14 | 260 ms | 680 ms |

One buffered press during the last 180 ms. Chain grace 320 ms. Stance timeout 1.65 s. Shared recovery delay 850 ms. Guard costs 0.75 on entry and every 250 ms, plus 8 per frontal block. Chip damage 20%. Movement caps are 6, 4.6 and 3.5 studs/s for stance, guard and swing. Reach 3.85 studs, height tolerance 2.1, attack and block dot thresholds 0.64 and 0.42. The server samples a 75 ms contact window, selects one eligible visible target and calls DamageService. Local motion starts immediately. Death follows existing ragdoll and respawn. No separate knockout meter.

## Regression results

- Two real Studio clients sent scripted requests. Menu and malformed requests caused zero damage. Simultaneous jabs took both players to 88 HP. Facing the attacker reduced the next hit to 2.4. Turning away took 12 with guard still up. The wall blocked all damage. In a crowd the selected player lost 12 while the other target remained at 73.6. Holding a drawn pistol rejected melee. A 5 HP victim reached zero, ragdolled and respawned. An early test allowed camera-relative turning to change the block angle. The retained fixture controls camera direction.
- Nine punches left 4 stamina. Subsequent server requests were denied during exhaustion. Recovery cleared exhaustion. The phone simulator registered HIT, GUARD press and release, and hid controls with a flashlight equipped. Four-way movement and punch inputs exercised the stance. Studio dummy testing exposed partial joint replication and duplicate respawns. Added rig readiness checks and one-shot death handling. Confirmed one replacement target at 100 HP.
- Two-second focused Studio RenderStepped samples on the deck measured 60.00 FPS idle and 60.03 guarding, with 95th-percentile frame times 17.97 and 18.14 ms. Unfocused runs measured about 15 FPS in both hub and deck. No 50-player, published-client, high-latency, physical mobile or 100 FPS certification. Full recoil/obstruction, armor, prone, crouched transitions, rapid direction reversals and every animation interruption were not exhaustively retested. The server validates equipment and body state. Open-menu state relies on a client notification. This is not a general movement anti-cheat.
- Local capture SM431-Combo.mp4 in the project's Project folder shows two combinations and defeat from a temporary side camera at about 30 FPS. The target began at 88 HP. The camera override existed only in Play mode.

## Sources

Changed AfterHoursView, MotionController, MovementController, InventoryService and StaminaService. Added MeleeConfig, MeleeController, MeleePose, MeleeService, MeleeLab and the client and server MeleePair fixtures.
