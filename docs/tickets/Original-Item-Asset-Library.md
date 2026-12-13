# Saint Mercer — Complete Original Item Asset Library

## Objective
Produce the entire item art library specified below, not a sample pack. Replace primitive placeholder visuals with cohesive, original, game-ready art for the existing and planned inventory, equipment and combat systems. All listed categories and variants are required production targets. If a target genuinely cannot be completed, report it explicitly rather than quietly omitting it or delivering a crude substitute.

## Boundaries
Work offline in Blender or another suitable local 3D pipeline. Do not open, close, restart, automate, publish or modify Roblox Studio or the live place. Do not change gameplay scripts, item definitions, existing animation assets or existing asset IDs. Preserve all approved files. No ripped assets, copied game meshes, unlicensed textures or third-party branding. Weapons are fictional, nonfunctional entertainment props; produce exterior visual meshes only, with cosmetic moving-part separation where appropriate. No real-world manufacturing drawings, internal working mechanisms or functional specifications.

## Art direction
Grounded stylized American urban sandbox, not military simulation. Restrained masculine/rugged visual language, credible proportions, contemporary civilian and industrial equipment, practical silhouettes, muted colors, matte nylon, canvas, leather, polymer, painted metal, subtle material wear. Avoid toy-like blocks, fantasy, sci-fi, excessive tactical accessories and generic primitive shapes. Higher tiers communicate improved construction, capacity and quality through design rather than arbitrary color changes or inflated size. Keep all tiers visually distinct. Cosmetic variants must not imply paid gameplay advantages.

## Required asset manifest
### Bags and storage
- Small sling bag, small daypack, medium utility backpack, large haul backpack, duffel bag.
- Generic loot pouch, stash duffel, loose plate storage pouch.
- Wearable and dropped presentations for each bag; preserve straps, believable seams, zippers and pockets. Provide suitable attachment metadata.
### Armor and equipment
- Basic, improved, heavy and assault plate carriers.
- Basic, improved, heavy and premium armor plates.
- Basic and upgraded pistol holsters.
- Basic and upgraded rifle slings.
- Light chest rig, utility belt, knee pads, tactical gloves.
- Empty and loaded carrier visual configurations where sensible, with distinct removable plate props.
### Fictional weapon art
- Service 9mm pistol, heavy revolver, compact backup pistol, full-size duty pistol, inexpensive worn pistol, premium tactical pistol.
- Civilian carbine, tactical carbine, heavy/battle rifle, shotgun, SMG, improvised-looking fictional long-gun prop.
- Crowbar and utility knife game props.
- Exterior visual models only; cosmetic slide/cylinder/magazine separation for animation where relevant, no functional internal geometry. Include held/world/holstered or slung visual presentation as applicable. Prioritize the existing 9mm and heavy revolver controller alignment.
### Ammunition and magazines (visual props)
- Pistol magazine, rifle magazine, revolver speedloader, loose pistol/revolver/rifle ammunition visual props, ammunition boxes, shotgun shell visual prop.
- Empty/partially loaded/full visual presentations where feasible without functional mechanical detail.
### Utilities and medical
- Basic and improved flashlight, bandage bundle, compact first-aid kit, larger medkit, water bottle, basic food item.
### Wearables
- Simple cap, beanie, gloves, work boots, sneakers, tactical boots, basic civilian belt, utility belt, knee pads, chest rig, holsters and slings as above.
- Neutral color variants where appropriate; no need for full outfits or new character bodies.
### Test coverage
Inspect current ItemDefinitions.lua, ContainerDefinitions.lua, HeldItemService.lua, EquipmentVisualService.lua, BackpackService.lua, inventory UI and relevant animation production manifests. Add any missing currently supported non-clothing placeholder item to the manifest. Record existing clothing assets separately and preserve them. Map every currently implemented item to an appropriate replacement model or explain the exception. Keep planned assets separate from currently implemented functionality.

## Technical requirements
Game-ready low-to-mid-poly topology, intentional silhouettes, clean normals, efficient UVs, consistent texel density, texture atlases where useful, material and texture budgets appropriate to 50-player servers and mobile. Prefer simple meshes and baked detail over excessive individual parts. Establish consistent scale from authorized local R15 rig and current asset placement contracts. Inspect approved animation hand poses and backpack/carrier alignment; provide orientation and pivot metadata, attachment transforms and cosmetic part names (including Muzzle visual attachment where applicable). Do not alter gameplay to accommodate art. No invented asset IDs.
Deliver editable .blend or equivalent source, Roblox-compatible FBX exports (GLB optional), PNG textures, transparent inventory thumbnails, three-quarter/front/side renders, mesh statistics and import notes. Reuse the same underlying mesh across presentations when suitable rather than duplicating geometry. Validate export round-trip, finite coordinates, mesh/material counts, texture references, normals, UVs, bounds, pivot alignment and missing dependencies. Provide wearable/held preview against the authorized R15 reference where available. Offline validation does not substitute for Studio testing.

## Delivery
New folder G:\Roblox\Projects\SaintMercer\AssetLibrary. Keep categories, source, exports, textures and previews organized. Deliver Review.html interactive offline gallery, manifest.csv and manifest.json, AssetProductionReport.md, validation.json, ImportInstructions.md, and reproducible generators if applicable. Manifest must include unique asset ID/name, category, tier, current or future item mapping, source/export/thumbnail paths, triangle count, materials, texture resolution, visual variants, attachment/pivot notes, validation status. Include grouped contact sheets for tier comparisons. Do not overwrite prior production output.

## Execution
Begin immediately. Produce all listed assets in category batches, prioritizing existing gameplay assets first, then all planned items. Review each batch and refine weak silhouettes and materials. No category is optional; do not stop after a handful of hero assets. Balance quality and throughput, reuse coherent design systems, and report any incomplete work honestly. No routine approval required. Finish with exact paths, total unique designs versus variants, coverage matrix, validation evidence, unresolved blockers and recommended integration order. Do not claim visual approval or in-engine readiness without review. No runtime integration tonight.
