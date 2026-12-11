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
| ClothingService and equip/unequip | Equip, unequip and reset requests logged successfully; jeans/shorts swapping verified |
| Wardrobe interface and respawn retention | Simplified hot swapping playtested successfully; respawn retention unverified |
| Original starter clothes and modesty fallback assets | Deferred until system works |
| Custom movement, camera and animations | Pending |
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
```

## Source files

- [CharacterAppearance](ServerScriptService/CharacterAppearance.server.lua): retrieves account avatar description on the server, preserves skin colors, head, classic face, mood animation and allowed hair/facial accessories, standardizes body scales and obtains clothing from ClothingService.
- [ClothingDatabase](ReplicatedStorage/ClothingDatabase.lua): defines Top and Bottom slots, starter and fallback item IDs, an alternate bottom and lookup functions. Used by ClothingService to populate avatar descriptions.
- [ClothingService](ServerScriptService/ClothingService.lua): maintains per-session wardrobe state, supplies spawn clothing, validates slot/item requests, applies fallback items on unequip, supports reset, and publishes equipped item attributes. Creates WardrobeRequest RemoteEvent automatically in ReplicatedStorage.

- [WardrobeController](StarterPlayer/StarterPlayerScripts/WardrobeController.client.lua): builds a temporary wardrobe UI, toggled with U or an on-screen button, sends item toggle requests and displays server-confirmed selection with green (equipped) and grey (unequipped) buttons. Selecting another item in the same slot swaps it; selecting the equipped item restores fallback clothing.

## Known issues and limitations

- Shirt asset 6558603469 failed approval in earlier testing. The integrated database uses previously rendered shirt 1804747 instead; spawn integration has been playtested without visible errors.
- Previous fallback items reused starter assets, making unequip visually identical. For private mannequin testing, fallback catalog IDs now use 0 (empty clothing slots). Roblox may apply default clothing automatically; do not bypass platform modesty protections. Restore distinct modesty clothing before release.
- Classic clothing cannot independently stack multiple shirt or pants textures; fallback items will substitute for removed clothing.
- In-experience avatar switching is not supported by the current account-description workflow.
- Other avatar types, respawn behavior, multiplayer replication and asset permissions require further testing.
- Server-side catalog/slot validation and request throttling are implemented but untested. All non-base catalog items are available for prototype testing; paid ownership checks and persistent storage are not implemented. Wardrobe state is session-only.

## Next milestone: Wardrobe V0.1

1. Install the updated ClothingDatabase and test empty-slot transitions in Studio.
2. Confirm clicking equipped items removes their classic clothing and clicking again restores it. Hot swapping has already been verified.
3. Test respawn retention and visibility to other players.
4. Create distinct original starter and fallback clothing when ready.
5. Return to character feel: acceleration, rotation, camera, custom locomotion animations and movement feedback.

## Development workflow

GitHub is the source-code repository; Roblox Studio is the runtime editor. There is no automatic synchronization yet.

- Copy the complete raw file from GitHub into its corresponding Studio script while playtesting is stopped.
- Save and playtest using the visible Studio Play/Stop buttons.
- Inspect Output and report errors before further changes.
- Keep source files clean: no version banners or unnecessary explanatory comments. Document implementation notes here and record changes in commit history.
- Maintain local .rbxl backups separately from the source repository.
