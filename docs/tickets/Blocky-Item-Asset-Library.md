# Saint Mercer — Complete Original Blocky Item Asset Library

## Assignment
Produce ALL assets listed below, including every variant. None are optional stretch goals. The goal is to replace primitive placeholder art and prepare a broad item library for future gameplay tests. Work autonomously in Blender or an equivalent offline modeling pipeline. If a genuine blocker prevents completion, report it explicitly; do not silently omit assets or count recolors as distinct models.

## Art direction (overrides previous instructions)
This is a blocky Roblox urban sandbox. Design premium, deliberately stylized low-poly props that fit the existing blocky R15 character proportions. Strong silhouettes, angular surfaces, restrained bevels, chunky readable shapes, matte materials, flat or subtly varied colors, minimal surface noise. Grounded modern civilian/industrial/urban styling, not photorealism, not military simulation, not sci-fi, not toy-like neon. No realistic scratches, photographic texture scans, microscopic detail, complex mechanical internals or unnecessarily dense meshes. Use shared palettes/materials, tasteful geometric detail, and tier differentiation through silhouettes and construction. Preview assets alongside the actual project rig at gameplay distance. All weapon-like props are fictional, nonfunctional exterior game meshes, with no functional internal geometry or manufacturing specifications.

## Boundaries
Do not open, close, restart, automate or modify Roblox Studio. No publishing, uploads, runtime scripts, game configuration or existing asset edits. Preserve all previous animation/audio/model files. Make original assets from scratch; no ripped or unlicensed marketplace assets. Inspect authorized local project references and repository item/container/held/equipment visual definitions for scale, attachment assumptions and current item IDs. Do not change gameplay tiers, stats, capacity, prices or monetization; tier assignments below are art candidates, not locked game balance.

## Mandatory manifest
Create distinct original designs for every entry. Provide world/inventory prop and wearable or held configuration wherever appropriate; configurations may reuse a mesh with different transforms. All assets must have preview thumbnails.
### Bags (5)
Small sling bag; small daypack; medium utility backpack; large backpack; duffel bag. Each with appropriate wearable and dropped-world configuration, simple strap geometry and clear capacity progression.
### Armor (8)
Basic, improved, heavy and assault carriers; basic, improved, heavy and premium plates. Each visually distinct, fitted to blocky torso or held-item context as appropriate. Keep plate and carrier geometry independent. No gameplay protection claims.
### Handgun-style fictional props (6)
Service pistol (existing pistol_9mm); heavy revolver (existing revolver_heavy); compact backup; full-size duty; inexpensive worn-looking variant (simple color/geometry); premium variant. Original exterior silhouettes, simple decorative separable slide/cylinder pieces if useful for later cosmetic animation; nonfunctional, no internal mechanisms.
### Long-gun-style fictional props (6)
Civilian carbine; tactical carbine; heavy rifle; shotgun; compact SMG; rough low-tier long-gun silhouette. Original nonfunctional exterior models only.
### Utility and inventory props (14)
Flashlight; bandage bundle; medkit; armor plate pouch; ammo box (fictional game prop); pistol magazine prop; revolver speedloader prop; loose revolver-round visual prop; rifle magazine prop; generic loot pouch; duffel stash bag; crowbar; utility knife prop; water bottle. All stylized, nonfunctional where applicable.
### Wearables (10)
Gloves (pair); cap; beanie; utility belt; light chest rig; knee pads (pair); boots/shoes (pair); standalone backpack strap accessory; basic holster; upgraded holster. Fit actual R15 reference, preserve natural joint movement, avoid clipping as far as offline inspection permits.
### Additional current items
Audit ItemDefinitions and ClothingDatabase. Identify all currently modeled-by-primitives item definitions not covered above; produce original art candidates for remaining physical inventory items as applicable. Do not replace avatar clothing textures or user avatar features indiscriminately; report scope and provenance.

## Tier design
Every tier has a distinct silhouette, not merely a recolor. Keep dimensions relative to actual blocky player rig, avoid giant gear. Bags visually communicate capacity; carriers visually communicate coverage/structure; weapon-like props visually distinguish game archetypes. Higher tiers look better constructed, not sci-fi. Use consistent neutral palette (charcoal, olive, muted tan, dark gray, restrained civilian colors). Color variants may be provided in addition to all required distinct assets.

## Technical delivery
New directory G:\Roblox\Projects\SaintMercer\AssetLibrary (if already exists, create noncolliding versioned subdirectory). Provide editable .blend source when Blender is available, individual Roblox import-ready FBX or GLB exports, texture PNGs only where needed, shared material definitions, preview PNGs, category contact sheets, and interactive local Review.html if practical. Supply a manifest CSV/JSON with unique ID, category, tier, current item mapping or future candidate, source/export paths, dimensions in reference rig units, triangle count, material count, pivot/attachment orientation, held/wearable/world configurations and known limitations. Logical pivots and named attachment reference empties; document coordinate conversion. Use simple collider suggestions separately, no actual game integration. Keep meshes efficient for 50-player servers and low-end mobile: prefer hundreds of triangles for small props, low thousands for complex wearables, few materials, no unnecessary texture maps, shared atlases where useful. Report actual budgets and exceptions. No invented Roblox asset IDs.

## Validation and review
Verify exported meshes reopen, no empty meshes or nonfinite geometry, valid transforms, correct normals, sensible bounds, no unintended duplicate faces, reasonable UVs when textured, appropriate naming and pivots. Render each asset from multiple angles and on blocky R15 rig where applicable; show held/holstered/backpack/armor combinations for clipping review. Compare silhouettes and palette across tiers. Provide AssetProductionReport.md, ImportInstructions.md, validation.json and a complete checklist of every required item with completed/deferred/failed status. Check preserved files before/after. Offline review cannot prove Studio import or runtime performance; state that clearly.

## Execution
Start with existing gameplay items, then complete every group. Do not stop after a sample pack or ask routine confirmation. Use repeatable procedural modeling tools where useful but ensure genuinely distinct, attractive designs. Prioritize complete coverage and consistent quality, not needless detail. Deliver as much as actually completed within available resources and explicitly identify any remaining work. No Studio or gameplay modifications.
