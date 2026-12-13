# Saint Mercer

A persistent multiplayer urban life sandbox built in Roblox Studio. Players start with $500 and build their own lives through legal careers, crime, policing, racing, automotive customization, businesses and social activities.

**Status:** Early prototype — character foundation and wardrobe development.

## Design direction

- Grounded, stylized fictional city with classic blocky R15 characters.
- Balanced economy, meaningful career progression, optional roleplay and solo/cooperative gameplay.
- Police earn pay based on arrests and criminal notoriety, and purchase equipment and vehicle upgrades.
- Escaping a pursuit does not remove the employment blacklist; legitimate jobs become available again after serving the sentence.
- Free-to-play with cosmetic purchases, optional cosmetic membership, private servers and eligible platform rewards or advertising. No pay-to-win, direct cash sales or paid progression advantages.

The feature pool is a long-term vision, not a launch scope.

## Development progress

| Feature | Status |
| --- | --- |
| Baseplate project and local/cloud saves | Complete |
| R15 block avatar and custom StarterCharacter | Playtested |
| Account skin colors, hair and custom head/face | Playtested on developer avatar |
| Restriction of account clothing and non-allowed accessories | Playtested on developer avatar |
| Temporary classic clothing | Playtested; latest shirt asset failed approval and fallback appeared |
| ClothingDatabase module | Integrated; spawn outfit playtested |
| ClothingService and equip/unequip | Hot swapping and visible classic clothing removal verified in Studio |
| Wardrobe interface and respawn retention | Body-aligned menu and front-facing camera visually verified; respawn retention and camera restoration unverified |
| Original starter clothes and modesty fallback assets | Deferred until system works |
| Custom movement | Developer reports working after removal of legacy PlayerModule dependency |
| Custom gameplay camera | Developer reports free mouse look and wardrobe handoff working |
| Custom locomotion animations | Seven R15 clips published; custom playback and landing interruption verified by developer |
| Economy, vehicles and other gameplay systems | Planned |

## Studio hierarchy

```text
ReplicatedStorage
  ClothingDatabase             (ModuleScript)
  AnimationConfig              (ModuleScript)
  FootstepConfig               (ModuleScript)
ServerScriptService
  CharacterAppearance          (Script)
  ClothingService              (ModuleScript)
StarterPlayer
  StarterCharacter             (R15 Block Avatar 2012 model)
  StarterCharacterScripts
  StarterPlayerScripts
    WardrobeController         (LocalScript)
    MovementController         (LocalScript)
    CameraController           (LocalScript)
    AnimationController        (LocalScript)
    BodyLeanController         (LocalScript)
    HeadTrackingController     (LocalScript)
    InputController            (ModuleScript)
    MobileControls             (LocalScript)
    FootstepController         (ModuleScript)
```

## Source files

- [CharacterAppearance](ServerScriptService/CharacterAppearance.server.lua): retrieves account avatar description on the server, preserves skin colors, head, classic face, mood animation and allowed hair/facial accessories, standardizes body scales and obtains clothing from ClothingService.
- [ClothingDatabase](ReplicatedStorage/ClothingDatabase.lua): defines Top and Bottom slots, starter and fallback item IDs, an alternate bottom and lookup functions. Used by ClothingService to populate avatar descriptions.
- [ClothingService](ServerScriptService/ClothingService.lua): maintains per-session wardrobe state, supplies spawn clothing, validates slot/item requests, applies fallback items on unequip, supports reset, and publishes equipped item attributes. Creates WardrobeRequest RemoteEvent automatically in ReplicatedStorage.

- [WardrobeController](StarterPlayer/StarterPlayerScripts/WardrobeController.client.lua): opens a body-aligned circular wardrobe using U only, temporarily frames the live character from the front and restores the previous camera when closed. Slot circles use projected R15 body-part heights. Upper Body and Lower Body open their available item lists, with server-confirmed green/grey states and hot swapping. Headwear, Facewear, Outerwear, Hands and Footwear are inactive placeholders pending real clothing slots.

- [MovementController](StarterPlayer/StarterPlayerScripts/MovementController.client.lua): retains native Humanoid controls, ramps movement speed, smooths facing direction, provides jogging (default, 14 studs/s), walking (Left Alt toggle, 7 studs/s), and sprinting (hold Left Shift, 22 studs/s). Disables movement controls while wardrobe is open and restores them on close.

- [CameraController](StarterPlayer/StarterPlayerScripts/CameraController.client.lua): mouse-driven orbit, zoom, smoothed follow, spherecast collision, mouse release for wardrobe and menus, and camera handoff.

- [AnimationConfig](ReplicatedStorage/AnimationConfig.lua): published animation IDs, reference speeds, looping, priorities and transition tuning.
- [AnimationController](StarterPlayer/StarterPlayerScripts/AnimationController.client.lua): loads tracks using the character's replicated Animator, replaces default Animate playback after successful loading, selects locomotion based on movement intent and Humanoid states, scales playback using horizontal velocity, crossfades tracks, handles wardrobe idle and respawns.

- [FootstepConfig](ReplicatedStorage/FootstepConfig.lua): temporary built-in audio sample, playback duration and volume.
- [FootstepController](StarterPlayer/StarterPlayerScripts/FootstepController.lua): reusable preloaded spatial emitters on HumanoidRootPart, with default running/landing sound muting for the local character. AnimationController triggers Walk/Sprint footstep markers and physical Landed events (including moving landings).

- [HeadTrackingController](StarterPlayer/StarterPlayerScripts/HeadTrackingController.client.lua): additive camera-direction neck overlay supporting Motor6D and AnimationConstraint. Speed-dependent yaw/pitch limits (idle 55/22 degrees, walk 45/20, sprint 15/8), rear-angle fade and hysteresis to prevent flips at the rear, smooth return to neutral during wardrobe, airborne, seated, menu, focus-loss and text-entry states. Joint is reacquired after appearance changes. Local prototype committed; awaiting Studio verification.

## Published animation assets

| Asset | ID |
| --- | --- |
| SM_Idle | 119114626259457 |
| SM_Walk | 126569900082323 |
| SM_Sprint | 123390957111409 |
| SM_Jump | 73548845044369 |
| SM_Fall | 109405893127797 |
| SM_Land | 108439527886186 |
| SM_Climb | 134904263423634 |

## Known issues and limitations

- Shirt asset 6558603469 failed approval in earlier testing. The integrated database uses previously rendered shirt 1804747 instead; spawn integration has been playtested without visible errors.
- Previous fallback items reused starter assets, making unequip visually identical. For private mannequin testing, fallback catalog IDs now use 0 (empty clothing slots). Roblox may apply default clothing automatically; do not bypass platform modesty protections. Restore distinct modesty clothing before release.
- Classic clothing cannot independently stack multiple shirt or pants textures; fallback items will substitute for removed clothing.
- In-experience avatar switching is not supported by the current account-description workflow.
- Other avatar types, respawn behavior, multiplayer replication and asset permissions require further testing.
- The wardrobe front-facing camera and handoff to the custom gameplay camera have been reported working. Dedicated collision, menu, respawn and movement-lock edge-case tests remain pending. Touch wardrobe opening and closing are implemented in the cross-platform input prototype; gamepad support remains deferred.
- Server-side catalog/slot validation and request throttling are implemented but untested. All non-base catalog items are available for prototype testing; paid ownership checks and persistent storage are not implemented. Wardrobe state is session-only.

## Next milestone: Character locomotion

1. Install AnimationConfig and AnimationController in Studio, retaining the default Animate script for fallback if loading fails.
2. Test idle, walk, jog, sprint, jump, fall, land, wardrobe idle, clothing swaps and respawns. Verify replication in multiplayer.
3. Tune playback reference speeds and transitions, then implement procedural body leaning and movement feedback.
4. Deferred wardrobe work: verify respawn retention, replication, camera restoration, additional viewport sizes and create original starter/modesty assets.

Movement is currently a client-side feel prototype, not a secure authoritative movement system. Default animations remain available as an asset-load fallback. Custom locomotion playback and start/stop transitions have been playtested by the developer. Jog temporarily reuses Sprint at reduced playback speed; reference speeds are provisional. Swimming, seating and ragdoll-specific animations are not implemented. Server-side movement validation, mobile sprint/walk inputs are implemented but unverified; vehicle integration is pending.

## Footstep prototype

- Walk v4, Sprint v2 and Land v2 were observed in Creator Dashboard with original IDs retained after marker editing. Runtime marker delivery verified by developer. Walk markers approximately 0.15 and 0.66 seconds; Sprint times not recorded.
- Use Overwrite an existing asset and Filter ID for future animation edits. Duplicate Walk 123857680694295 is unused. Fall 109405893127797 remains active regardless of its dashboard label; rename to SM_Fall after verifying the clip.
- Provisional audio sources: [Concrete 1](https://create.roblox.com/store/asset/87061775498714), [Concrete 2](https://create.roblox.com/store/asset/18984787734), [Grass](https://create.roblox.com/store/asset/133687456650659), [Wood](https://create.roblox.com/store/asset/118963081526014). Audio duration, permissions, quality and attribution requirements need verification. These provisional IDs are no longer active. All surfaces and landing currently use the same temporary built-in sample. LandingImpact animation marker is not consumed because moving landings skip the Land clip. Physical landing events trigger audio instead.
- Initial implementation is local-only; remote-player synchronized audio and broader material coverage are pending. Debug marker output is enabled for testing. Default sound muting and wardrobe suppression require runtime verification.

## Development workflow

GitHub is the source-code repository; Roblox Studio is the runtime editor. There is no automatic synchronization yet.

- Copy the complete raw file from GitHub into its corresponding Studio script while playtesting is stopped.
- Save and playtest using the visible Studio Play/Stop buttons.
- Inspect Output and report errors before further changes.
- Keep source files clean: no version banners or unnecessary explanatory comments. Document implementation notes here and record changes in commit history.
- Maintain local .rbxl backups separately from the source repository.

## Third-party asset credits

- **godofsun95** — R15 Animation Pack (candidate locomotion assets, imported for evaluation). Source: [Roblox Developer Forum](https://devforum.roblox.com/t/r15-animation-pack/2690333), file `lol_r15_anims.rbxm`. The source author requests in-game attribution. The imported demo rig is named `godofsun95`; the forum author is currently displayed as `anon91967745`, so confirm the preferred credit name before release. Add in-game credits if any clips are retained. Imported clips: Climb, Fall, Idle, Jump, Land, Sprint, Walk. All seven clips passed developer preview and were published under the developer account with attribution; gameplay playback verified on the developer avatar; multiplayer permissions and replication remain to be tested.

## Locomotion polish update

- Developer verified improved start/stop transitions and synchronized temporary footstep playback. MovementController exposes intended gait speed; AnimationController selects gait from intent, scales playback by velocity, interrupts landing recovery when moving, and uses a faster stopping threshold.
- Footstep audio currently uses a single built-in temporary sample and reusable preloaded emitters on HumanoidRootPart. Surface-specific audio and multiplayer footsteps are deferred until environmental development.
- [BodyLeanController](StarterPlayer/StarterPlayerScripts/BodyLeanController.client.lua): additive local R15 Waist overlay supporting Motor6D and AnimationConstraint, using acceleration and turn rate with smoothing. Limits are 8 degrees pitch and 12 degrees roll. Suppressed during wardrobe, airborne and seated states. Developer verified the dynamic effect after an AnimationConstraint diagnostic; multiplayer replication is not implemented.

## Cross-platform input prototype

- Developer verified head tracking and dynamic FOV locally. The restricted Proving Grounds QA experience (universe 10785508270, place 133351465612805) has hosted desktop and Android players together at the hub. QA map source is maintained separately on dev/proving-grounds.
- [InputController](StarterPlayer/StarterPlayerScripts/InputController.lua): shared client gait and wardrobe actions, preferred-input detection, right-side touch orbit and two-finger pinch, focus/menu handling. Retains U, Left Alt and held Left Shift on desktop.
- [MobileControls](StarterPlayer/StarterPlayerScripts/MobileControls.client.lua): touch-only Walk, Sprint and Clothes buttons with gait indication, native joystick and jump retained. Sprint is a toggle on touch; keyboard sprint remains held. The wardrobe has a touch Close button and larger item targets. CameraController uses the shared touch gestures while retaining desktop mouse controls, collision, zoom and dynamic FOV.
- Install both new scripts and replace MovementController, CameraController and WardrobeController together in the cloud QA place before publishing. The local QA binary and dev/proving-grounds branch have not been updated by this change; do not overwrite the newer cloud scripts with an older binary. Mirror the same complete files into the production development place when ready. Physical Android input, hybrid devices, small viewport layout, simultaneous joystick/camera input and desktop regression tests remain pending. Gamepad, procedural replication and remote footsteps remain deferred.

## Crouching animation credit

Original R15 Crouch Idle and Crouch Walk animations by [ReavanNawxy](https://create.roblox.com/store/asset/134326820545987/R15-Crouch-Animation), adapted for Saint Mercer. Verify redistribution and modification permissions before public release.

## BeanyStudios animation credits

Original animations by **BeanyStudios**, from [R6 & R15 Combat & Movement Animation Pack — Free Sample](https://beanystudios.itch.io/free-sample-r6-r15-combat-movement-animation-pack-20-animations). Retain attribution in the game's credits and published asset descriptions. Do not redistribute the original animation bundle as a standalone product.

| Published asset | ID | Use |
| --- | --- | --- |
| SM_StrafeLeft | 112821304111168 | Aim-only left strafe |
| SM_Strafe | 78614976075880 | Assumed right strafe; verify direction in Studio |
| SM_Pistol | 136290049509377 | Assumed pistol aim; reserved for weapon layer |
| SM_PistolShoot | 102847379523519 | Reserved for firing animation |

Phase 7A.1: standing aim locomotion blends forward/reversed existing walk with imported left/right strafe based on character-relative movement. Optional animation loading cannot block base locomotion. Crouched aim reuses existing crouch walk (reverse for backwards); dedicated crouch strafing remains pending. Aim footsteps use provisional distance-based cadence until marker timing is authored. Asset permissions, direction, blending, pose quality and multiplayer playback remain to be validated in Studio. Ordinary locomotion is unchanged.
