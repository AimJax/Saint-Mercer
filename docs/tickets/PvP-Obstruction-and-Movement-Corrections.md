# Saint Mercer — PvP Obstruction and Movement Corrections

Baseline: Proving Grounds cloud version 414, Git 658238aba2095965844d2df60c282bff50850de7. Verify actual current state and back up before edits. Work in the authorized open Studio project. Preserve urban RP identity, existing UI, approved locomotion and shared sidearm handling. No live publication, new models, rifle gameplay or tactical leaning.

## 1. Obstructed aiming
Owner reports drastic unnatural rightward arm rotation when aiming near a wall or view obstruction. Reproduce on both sidearms, standing/crouched/prone, approaching and leaving walls and corners. Inspect camera collision, convergence target changes, near-distance singularities, pose offsets, joint limits, smoothing and layer ownership. Keep natural visual posture and continuous rotations even when the view is obstructed. Preserve existing server obstruction checks and shot validation; do not allow shooting through cover. Avoid arbitrary changes to weapon balance or the approved unobstructed pose. Verify actual gameplay visuals and existing combat regression cases.

## 2. Preserve prone near walls
Owner reports forced standing when a wall is in front of a prone avatar. Separate eligibility to enter a posture, ongoing posture validity, movement clearance and permission to stand. A forward obstruction alone must not force standing. Keep prone while stationary or moving against an obstacle; block incompatible movement using existing collision/clearance infrastructure. Preserve real safety constraints and existing collider limitations. Do not introduce wall clipping or low-tunnel traversal. Test forward, backward and lateral approaches, corners, slopes, repeated contact and respawn. Explicit stance changes and sprint requests may raise posture only when safe.

## 3. Sprint directly from crouch/prone
Owner wants W+Shift to smoothly rise from crouch or prone and sprint without pressing C/Ctrl first. Implement coordinated stance request and gait intent; validate standing clearance and current state on server. Remain in current posture if standing is blocked. Respect existing stamina, incapacitation, airborne and weapon-state restrictions. Cancel pending sprint on release, focus loss, inventory, death or invalid state; handle latency and repeated inputs without stuck states or speed bypass. Preserve natural interruptible transitions, avoid sliding/snapping. Extend equivalent behavior to existing mobile sprint input. Do not change normal gait speeds or crawl speed.

## 4. Autonomous QA
Find and fix related obstruction, posture and sprint-transition defects not reported by owner. Test actual Studio gameplay, both sidearms, ordinary movement, ADS, recoil continuity, hit registration, hit confirmation, armor feedback, reload, inventory and ragdoll regression. Test two-client posture replication and mobile simulation where available; distinguish actual results from untested cases. Keep diagnostics development-only. Do not expand into unrelated systems.

## Delivery
Apply changes directly to actual open Proving Grounds project, save cloud edit without live publishing, commit and push all changed scripts/tests/docs to AimJax/Saint-Mercer, verify remote and Studio sources. Provide exact script inventory with types, hierarchy, full pinned raw URLs, root causes, test evidence, remaining blockers, cloud version, commit and rollback. No manual snippet edits. Preserve intervening work and never force push.
