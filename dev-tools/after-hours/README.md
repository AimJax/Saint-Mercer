# Mercer After Hours

Proving Grounds, place 133351465612805. Baseline 417 at 6e385d368af4bd610b9be989d584fb3742a8b3b1. The working session reconnected at cloud 419 with the in-progress changes intact. The latest verified [Version History entry](Receipt.png) is cloud 423, an autosave. A subsequent explicit Save to Roblox succeeded without a separate version number. All 20 edited Studio sources matched staged Git content after line-ending normalization. This delivery is a Studio save only.

## Desktop controls

| Action | Control |
|---|---|
| Inventory | Tab or click Inventory |
| Select and see actions | Left or right click |
| Move, equip, exchange or assign | Drag to the destination. A red target rejects placement. Release outside panels to drop. |
| Rotate | R while dragging or with an item selected |
| Quick transfer | Shift-click |
| Primary and sidearm | 1 and 2 toggle weapons stored in equipped gear |
| Five general shortcuts | 3 through 7. Right-click a shortcut inside inventory to clear. |
| World actions | E to use or inspect, hold E then release to pick up a container |
| Aim and fire | Right and left mouse buttons |
| Held utility | Left click. L remains a flashlight alias. |
| Reload | R outside inventory |
| Movement | Shift sprint, C crouch, Ctrl prone, Alt walk, Space jump |

## Review captures

These are Studio Play recordings at original elapsed speed, encoded without sound at 15 fps. The original Studio capture cadence is variable. The before stills come from the baseline video. In-progress captures include an earlier header position and the earlier night shortcut. The HD captures show the final desktop layout.

| Scenario | Evidence |
|---|---|
| Baseline | [HUD](Hud417.jpg) · [Inventory](Before.jpg) · [Video](inventory417.mp4) |
| Desktop | [HUD](Hud.jpg) · [Armed](Armed.jpg) · [Selection](Second.jpg) · [HD](HD.jpg) · [Full HD](FullHD.jpg) |
| Item placement | [Open, blur, drag, shortcuts and avatar rotation](desktop.mp4) · [Rifle rotation](rotate.mp4) |
| Equipment | [Loadout](equipment.mp4) · [Plate wear](armor.mp4) · [Condition](Armor.jpg) · [Replacement, sidearm swap and keys](swap.mp4) |
| Interactions | [Tap and hold E](interaction.mp4) · [Night](Night.jpg) · [Touch](MobileFinal.jpg) |

## Implementation

UITheme owns the palette, semantic status hues, typography, corners, timing, tween helpers and rate-limited built-in audio. MercerBindings defines action defaults and shortcut legends. The desktop and touch inventories consume the same server snapshot format. Only the desktop uses the three-region layout and a Lighting blur. The blur fades from zero to 17 with a 180 ms entrance and a 130 ms exit. A generation counter prevents late responses or delayed cleanup from overwriting a reopened view.

The catalog builds display copies once from existing equipment factories. Item viewports are pooled by model, dimensions and rotation. Empty cells use ordinary frames. The avatar is an independent local snapshot with drag rotation and equipment invalidation. The hidden grid is reused after a matching server snapshot. Open ground containers refresh at a bounded interval. No new global character render loop was added.

The existing 8 by 6 personal grid, 6 by 5 bag, 4 by 2 rifle, 2 by 1 sidearms and 1 by 1 bandages are unchanged. The rifle remains a storage and handling placeholder. Changing it to six cells would alter placement compatibility. There is no compact firearm definition. The real carrier holds one 2 by 2 plate. Replacement validates the better spare, then exchanges it with the worn plate in the original space. This uses the existing quick plate transaction. No protection values, animation assets or combat balance changed.

Nearby prompts use a shared dispatcher with visibility, distance, priority, screen direction, target retention and release validation. The server checks range, occlusion and character state for dropped items. The inventory retains revision checks, container ownership and validation. The combat lab retains its development-only M menu and G clear action.

## Studio lab

In Studio Play at Proving Grounds, press I to enter or leave the isolated deck. Close inventory before changing fixtures. 8 selects an initially empty personal grid, 9 a sample with a loaded bag, 0 a full grid and minus the original. These are separate mutable containers with independent shortcuts. Worn gear stays equipped. Equals sets an installed plate to 45%. Right bracket changes local lighting. Drop sample items from inventory to test neighboring prompts. Leaving returns to the original grid. Stop Play for a fresh test. The lab is unavailable outside Studio.

## QA and limitations

The first render stopped at an icon helper that wrote Text on a Frame. The corrected helper accepts both frames and buttons. Diagnostics overlapped the header, so inventory hides and restores that HUD. Pointer coordinates were displaced by the CoreGui inset in drag math. The corrected path uses the same origin as AbsolutePosition. A separate lab teardown bug allowed two owners to destroy the active container. The lab now skips that container while the inventory service owns it.

Solo Play covered actual clicks, quick assignment, gear drag, carrier install and replacement, both weapon slots, the revolver exchange, 3 for flashlight, rejected rotation under collision and successful 2 by 4 rifle rotation after clearing space. E opened a dropped backpack and held E removed it from the world. Rapid toggles and death cleared blur. The 9mm went 15 to 14 to 15 after fire and reload. Both crouched and prone sprint rises reached WalkSpeed 22. These are smoke tests. Full locomotion, ragdoll, every possible drag destination and all five shortcut keys were not separately retested.

The first two-client harness timed out waiting for appearance setup. With character-root readiness, two runs passed private access denial, overlapping placement denial, stale revision rejection, drawn sidearm exchange, holster, damaged plate exchange, simultaneous viewers of one dropped bag, competing withdrawals at the same revision and pickup by the other player with contents retained. The writes were serialized. The original owner lost access after pickup. Reproduce with StudioTestService ExecuteMultiplayerTestAsync using 2 clients and argument AfterHoursPair.

[Measurements](measurements.json) include raw cycles. [Benchmark](Benchmark.client.lua) is a temporary Play-only PlayerGui LocalScript. Warm open to first populated frame measured 66–102 ms. Grid redraw took 0.87–2.40 ms with reuse versus 19.17–34.11 ms before caching in a different loadout. Avatar clone and framing took 5.85–9.87 ms. External close to disabled blur took 195–201 ms including the cleanup margin. Residual blur was zero on all 12 cycles. One uncached 48-item lab draw took 50.8 ms. Total client memory moved from 3275.4 to 3278.9 MB across warm cycles. This short sample cannot establish long-term stability. Closed, populated with blur and populated without blur each measured 15 FPS. Studio background rendering varied during this session. High-refresh performance, exact drag latency, physical phones and 50-player load remain unverified.

The desktop size probe found no TextFits failures at 1280 by 720, 1920 by 1080, 2560 by 1440 or 2560 by 1080 in the sampled layouts. This checks the canvas and text bounds, not every item combination. Studio HD and Full HD simulators reported 1279 by 720 and 1919 by 1079. A separate [large touch simulation](QHD.jpg) used the default phone form. An iPhone 17 Pro simulation confirmed the touch joystick, buttons and opening inventory via the bag icon. Touch UI retains the earlier composition. Hybrid touch-capable computers currently choose the touch inventory. Only existing wardrobe items, bag and equipment definitions are available. Avatar accessories render from the character. No new wearable catalog or 3D assets were made.

The [desktop 1440p capture](Desktop1440.jpg) ran at 2559 by 1440 in the custom desktop simulator. All simulators were reset. [Combat log](combat.json) records the separate two-client MercerAcceptance run. Fifteen shots produced hit receipts, including armor absorption and break, a crouched torso hit, a prone head hit, elimination, respawn and moving exchanges. This verifies the event path. Audio playback and hitmarker timing were not independently measured.

## Studio source inventory

- `ReplicatedStorage/MercerBindings.lua`
- `ServerScriptService/AfterHoursCatalog.server.lua`
- `ServerScriptService/AfterHoursPair.server.lua`
- `ServerScriptService/InventoryLab.lua`
- `ServerScriptService/InventoryService.server.lua`
- `ServerScriptService/PromptKeys.server.lua`
- `StarterPlayer/StarterPlayerScripts/AfterHoursInventory.lua`
- `StarterPlayer/StarterPlayerScripts/AfterHoursPair.client.lua`
- `StarterPlayer/StarterPlayerScripts/AfterHoursView.lua`
- `StarterPlayer/StarterPlayerScripts/CombatFeedback.lua`
- `StarterPlayer/StarterPlayerScripts/HeldItemController.client.lua`
- `StarterPlayer/StarterPlayerScripts/InputController.lua`
- `StarterPlayer/StarterPlayerScripts/InteractionPromptController.client.lua`
- `StarterPlayer/StarterPlayerScripts/InventoryController.client.lua`
- `StarterPlayer/StarterPlayerScripts/InventoryLab.client.lua`
- `StarterPlayer/StarterPlayerScripts/StatsHUD.client.lua`
- `StarterPlayer/StarterPlayerScripts/UITheme.lua`
- `StarterPlayer/StarterPlayerScripts/WardrobeController.client.lua`
- `StarterPlayer/StarterPlayerScripts/WeaponController.client.lua`
- `StarterPlayer/StarterPlayerScripts/WeaponFireController.client.lua`

## Rollback

Restore Proving Grounds cloud version 417 in place version history and save a new private version. To roll back source, revert the delivery commit on main and push the revert. Verify the restored scripts against 6e385d368af4bd610b9be989d584fb3742a8b3b1. The local rollback/afterhours417 branch and Backups/afterhours417.zip are source checkpoints. The archive SHA-256 is 24A4E9C9B133AF7A7CE14EAB0F98D003F19D076CD978006B1576A559FEABF78F. Do not publish as part of rollback.
