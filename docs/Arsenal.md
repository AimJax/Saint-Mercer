# Saint Mercer • Proving Grounds arsenal

The Arsenal Supply Crate is between the 50 and 100 stud lanes at (-606, 97.25, 86). Tap the prompt or press E to open it. Hold and release to restock missing slots. Use Shift-click on desktop or the transfer arrows and tap on touch. The shared 8×15 grid accepts withdrawals only. The server provides 12 firearms, ten model-specific spare magazines, three 120-round stacks per caliber, a holster and a sling. Restocking preserves existing item IDs and player inventories. Generation runs in Studio or place 133351465612805.

## Catalogue and provisional balance

The first six use the pistol holster. The final six use the sling. Range is in studs. Spread and camera impulse are degrees. Times are seconds. The paired test column records another client finding the held mesh and muzzle, a confirmed one-round decrement and a return to full after reload.

| Firearm | Source → item | Cells / kg | Ammo / magazine / capacity | Mode / RPM | Damage / range / spread | Reload / raise / lower | Pitch kick / side / recovery | Audio pitch / flash | Paired test |
|---|---|---|---|---|---|---|---|---|---|
| Metro 9mm | service → pistol_9mm | 2×1 / .8 | ammo_9 / mag_metro / 15 | Semi / 260 | 26 / 300 / .16 | 1.8 / .18 / .14 | 3.5 / .65 / .18 | 1 / 1 | Pass |
| Canyon Revolver | wheel → revolver_heavy | 2×1 / 1.3 | ammo_44 / internal / 6 | Semi / 90 | 62 / 300 / .13 | 3 / .30 / .21 | 8 / 1.4 / .42 | 1 / 1.6 | Pass |
| Pocket Compact | backup → backup | 2×1 / .55 | ammo_9 / mag_pocket / 8 | Semi / 310 | 22 / 165 / .33 | 1.52 / .12 / .10 | 4 / .78 / .19 | 1.17 / .78 | Pass |
| Patrol Duty | duty → duty | 2×1 / 1.05 | ammo_9 / mag_duty / 18 | Semi / 275 | 25 / 270 / .14 | 2.05 / .23 / .18 | 3 / .58 / .17 | .94 / 1.05 | Pass |
| Yard Sidearm | budget → budget | 2×1 / .89 | ammo_45 / mag_yard / 7 | Semi / 195 | 35 / 190 / .29 | 2.15 / .20 / .16 | 5.3 / 1 / .28 | .83 / 1.2 | Pass |
| Crown .45 | premium → premium | 2×1 / 1.18 | ammo_45 / mag_crown / 10 | Semi / 210 | 32 / 280 / .11 | 1.96 / .26 / .19 | 4.7 / .77 / .24 | .89 / 1.15 | Pass |
| Broadway Carbine | civic → test_rifle | 4×2 / 3.2 | test_ammunition / test_magazine / 20 | Semi / 320 | 34 / 430 / .09 | 2.32 / .32 / .24 | 3.3 / .51 / .16 | .78 / 1.3 | Pass |
| Pier Carbine | patrol → patrol | 4×2 / 3.6 | test_ammunition / mag_pier / 30 | Auto / 600 | 25 / 360 / .24 | 2.7 / .37 / .29 | 2.9 / .67 / .2 | .86 / 1.25 | Pass |
| Granite Rifle | heavy → heavy | 4×2 / 4.7 | ammo_308 / mag_granite / 10 | Semi / 138 | 56 / 540 / .055 | 3.15 / .48 / .36 | 7.2 / 1.12 / .39 | .88 / 1.55 | Pass |
| Orchard Slug | field → field | 4×2 / 3.45 | ammo_shell / internal / 5 | Pump / 68 | 72 / 150 / .42 | 3.8 / .35 / .27 | 9 / 1.3 / .5 | .77 / 1.7 | Pass |
| Alley SMG | compact → compact | 3×2 / 2.25 | ammo_9 / mag_alley / 25 | Auto / 750 | 17 / 180 / .45 | 2.1 / .24 / .18 | 1.95 / .55 / .14 | 1.09 / .88 | Pass |
| Switchyard Rifle | salvage → salvage | 4×2 / 3.1 | ammo_308 / mag_switch / 5 | Semi / 108 | 59 / 355 / .21 | 2.5 / .29 / .22 | 8.2 / 1.5 / .44 | 1.11 / 1.5 | Pass |

The legacy test_ammunition ID denotes 5.56. The Orchard uses a single slug per shot. Each gun starts loaded. Reload consumes carried loose rounds first, then rounds from matching spare magazines. Partial magazines keep their remaining rounds. Empty spare magazines are consumed. No physical detachable magazine exchange is simulated. The server rechecks active ownership and reserve location at completion.

## Asset audit

The original FieldKit manifest and Exterior passes 01 and 02 cover the same twelve designs. All twelve have complete static exteriors and a shared matte palette, without separate animated internals. The original Metro and Canyon had working profiles and placeholder parts. Broadway was a carry-only test rifle. The other nine had no working profiles. The library also includes generic long and short magazine props, a revolver round and a speedloader. The inventory uses its existing supply indicators. There are no model-specific moving magazines. No additional named guns surfaced in five local binary place files or the local Git history search. Historical cloud revisions were not individually opened.

The geometry packer reads original Exterior 02 component vertices, faces, palette keys and reference points. It quantizes coordinates to 1/8000 stud. The server builds one reusable colored mesh per design and uses component bounds if mesh creation fails. Mesh and Image APIs were enabled for Proving Grounds. Muzzle references come from the original finish pass. Ejection points are estimated. The cylinder retains cases. Rifle support-hand adjustment is visual. The original R15 pose stack supplies hold, shot, draw, holster, stance and reload clips. The two available shot recordings are varied by pitch and EQ. Reload and empty cues reuse the existing handling sample. Separate recordings per firearm and moving action parts remain open.

## Verification • 18 December 2026

The paired Studio run used real players and game remotes. Both players inspected the shared stock. A stale withdrawal failed, restock returned to 42 items, and the Pier entered the sling. Both players fired at one another. Foreign ownership and malformed targets were rejected. A dropped Pocket transferred with the same ID. Raw results from the paired run before the final support-hand adjustment follow.

```json
[
  "done",
  [
    "two viewers, stale denied, restocked",
    [
      "pistol_9mm",
      "mesh",
      "Miss  0",
      true,
      true
    ],
    [
      "duty",
      "mesh",
      "Miss  0",
      true,
      true
    ],
    [
      "revolver_heavy",
      "mesh",
      "Miss  0",
      true,
      true
    ],
    [
      "premium",
      "mesh",
      "Miss  0",
      true,
      true
    ],
    [
      "backup",
      "mesh",
      "Miss  0",
      true,
      true
    ],
    [
      "budget",
      "mesh",
      "Miss  0",
      true,
      true
    ],
    [
      "test_rifle",
      "mesh",
      "Miss  0",
      true,
      true
    ],
    [
      "patrol",
      "mesh",
      "Miss  0",
      true,
      true
    ],
    [
      "heavy",
      "mesh",
      "Miss  0",
      true,
      true
    ],
    [
      "field",
      "mesh",
      "Miss  0",
      true,
      true
    ],
    [
      "compact",
      "mesh",
      "Miss  0",
      true,
      true
    ],
    [
      "salvage",
      "mesh",
      "Miss  0",
      true,
      true
    ],
    "foreign Equipment  0",
    [
      "Hit UpperTorso 26",
      "Hit Arms 12.5",
      87.5,
      74
    ],
    "malformed Invalid  0",
    [
      "-591, 96.37999725341797, 53",
      "-591.0520629882812, 96.37999725341797, 52.799564361572266",
      "-591, 99.19921875, 56"
    ],
    "claimed true",
    "drop pickup retained id"
  ]
]
```

The helper in dev-tools/arsenal-pair.luau wraps the test in temporary Studio scripts. No fixture is installed in the saved place. A separate desktop run exercised Broadway crouch, strafing, shooting and a dummy hit. A simulated iPhone 17 Pro opened the crate and transferred Crown after a prompt binding fix. The standard Studio container checks passed 20/20.

Matched hub runs used a six-second warmup after inventory initialization and 300 RenderStepped samples. Baseline 9dd8f67 averaged 60.01 FPS with 17.93 ms p95 frame time and 4,002 workspace descendants. The integration averaged 59.99 FPS with 18.03 ms p95 and 4,014 descendants. These samples precede the last rifle hand adjustment. Studio's frame cap limits interpretation.

Not certified in this pass: physical phones, 50-player load, 100 FPS in Player, exhaustive cadence and obstruction abuse, every animation angle for each firearm, and full regression of melee, stamina, armor, death, ragdoll and respawn. Automated observation of remote meshes does not establish visual alignment for every animation.
