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
| Custom locomotion animations | Next: prepare R15 animation rig and author clips |
| Economy, vehicles and other gameplay systems | Planned |

## Studio hierarchy

```text
ReplicatedStorage
  ClothingDatabase             (ModuleScript)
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
```

## Source files

- [CharacterAppearance](ServerScriptService/CharacterAppearance.server.lua): retrieves account avatar description on the server, preserves skin colors, head, classic face, mood animation and allowed hair/facial accessories, standardizes body scales and obtains clothing from ClothingService.
- [ClothingDatabase](ReplicatedStorage/ClothingDatabase.lua): defines Top and Bottom slots, starter and fallback item IDs, an alternate bottom and lookup functions. Used by ClothingService to populate avatar descriptions.
- [ClothingService](ServerScriptService/ClothingService.lua): maintains per-session wardrobe state, supplies spawn clothing, validates slot/item requests, applies fallback items on unequip, supports reset, and publishes equipped item attributes. Creates WardrobeRequest RemoteEvent automatically in ReplicatedStorage.

- [WardrobeController](StarterPlayer/StarterPlayerScripts/WardrobeController.client.lua): opens a body-aligned circular wardrobe using U only, temporarily frames the live character from the front and restores the previous camera when closed. Slot circles use projected R15 body-part heights. Upper Body and Lower Body open their available item lists, with server-confirmed green/grey states and hot swapping. Headwear, Facewear, Outerwear, Hands and Footwear are inactive placeholders pending real clothing slots.

- [MovementController](StarterPlayer/StarterPlayerScripts/MovementController.client.lua): retains native Humanoid controls, ramps movement speed, smooths facing direction, provides jogging (default, 14 studs/s), walking (Left Alt toggle, 7 studs/s), and sprinting (hold Left Shift, 22 studs/s). Disables movement controls while wardrobe is open and restores them on close.

- [CameraController](StarterPlayer/StarterPlayerScripts/CameraController.client.lua): mouse-driven orbit, zoom, smoothed follow, spherecast collision, mouse release for wardrobe and menus, and camera handoff.

## Known issues and limitations

- Shirt asset 6558603469 failed approval in earlier testing. The integrated database uses previously rendered shirt 1804747 instead; spawn integration has been playtested without visible errors.
- Previous fallback items reused starter assets, making unequip visually identical. For private mannequin testing, fallback catalog IDs now use 0 (empty clothing slots). Roblox may apply default clothing automatically; do not bypass platform modesty protections. Restore distinct modesty clothing before release.
- Classic clothing cannot independently stack multiple shirt or pants textures; fallback items will substitute for removed clothing.
- In-experience avatar switching is not supported by the current account-description workflow.
- Other avatar types, respawn behavior, multiplayer replication and asset permissions require further testing.
- The wardrobe front-facing camera and handoff to the custom gameplay camera have been reported working. Dedicated collision, menu, respawn and movement-lock edge-case tests remain pending. Touch/gamepad opening controls are deferred; U is currently the only toggle.
- Server-side catalog/slot validation and request throttling are implemented but untested. All non-base catalog items are available for prototype testing; paid ownership checks and persistent storage are not implemented. Wardrobe state is session-only.

## Next milestone: Character locomotion

1. Generate a separate R15 Block Avatar (2012) in Workspace as an animation authoring rig, without modifying StarterCharacter.
2. Author or acquire suitable idle, walk, jog and sprint loops; publish authorized animation assets and record their IDs.
3. Implement animation playback and speed-aware blending; then add jump/landing and movement feedback.
4. Deferred wardrobe work: verify respawn retention, replication, camera restoration, additional viewport sizes and create original starter/modesty assets.

Movement is currently a client-side feel prototype, not a secure authoritative movement system. Default animations remain in place; the custom camera is installed. Server-side movement validation, mobile sprint/walk inputs and vehicle integration are pending.

## Development workflow

GitHub is the source-code repository; Roblox Studio is the runtime editor. There is no automatic synchronization yet.

- Copy the complete raw file from GitHub into its corresponding Studio script while playtesting is stopped.
- Save and playtest using the visible Studio Play/Stop buttons.
- Inspect Output and report errors before further changes.
- Keep source files clean: no version banners or unnecessary explanatory comments. Document implementation notes here and record changes in commit history.
- Maintain local .rbxl backups separately from the source repository.

## Third-party asset credits

- **godofsun95** — R15 Animation Pack (candidate locomotion assets, imported for evaluation). Source: [Roblox Developer Forum](https://devforum.roblox.com/t/r15-animation-pack/2690333), file `lol_r15_anims.rbxm`. The source author requests in-game attribution. The imported demo rig is named `godofsun95`; the forum author is currently displayed as `anon91967745`, so confirm the preferred credit name before release. Add in-game credits if any clips are retained. Imported clips: Climb, Fall, Idle, Jump, Land, Sprint, Walk. No clips have been approved or published yet.
