# Test weapons

Twenty-four weapons in `src/shared/SharedWeaponSystem/WeaponData/Test*.luau`. They share
defaults from `Utils/TestWeaponBase.luau`, so each file shows only what makes it different.
Delete the `Test*` files and `TestWeaponBase.luau` when you are done.

## Setup

1. `rojo serve` and sync, so the modules exist in the place.
2. Paste `tests/CreateTestTools.luau` into the Studio command bar (Edit mode). It puts one
   tool per `Test*` module in StarterPack and adds three dummies. Save the place.
3. Press Play. For the animation and team tests use **Test > Clients and Servers** with at
   least 2 players.

A tool is a gun when it has the `PekuGun` tag and a `WeaponData` attribute naming the module.
Open Output while testing: the server logs anything that is wrong.

**Reading damage:** shoot `Dummy_Tough` (10000 HP). Damage dealt = `10000 - Health`.
`Dummy` has 100 HP and dies. `Dummy_NoDamage` carries the `NoDamage` tag.

## Fire modes

| Weapon | What it tests | Expect |
| --- | --- | --- |
| `TestSemi` | Semi-auto | One shot per click. Holding the button does not repeat. |
| `TestAuto` | Full auto, 10 shots/s | Fires while held, stops on release. |
| `TestBurst` | Burst of 3, 0.5s cooldown | Each click is exactly 3 shots. Releasing mid-burst still finishes it. A second click within 0.5s of the first is ignored. |
| `TestCooldown` | `FIRE_COOLDOWN` 1.5s | Spam-clicking fires only once per 1.5s. |
| `TestHighRate` | 100 shots/s, several shots per frame | Ammo drops 100 per second and the count stays correct; no server errors. **Sweep the camera across a wall while firing:** the hits form an even line or arc, not clumps of shots on the same point. Standing still, every shot lands on the same spot (spread aside). |
| `TestSpray` | 6 degrees of spread | Hits scatter widely around the aim point. |
| `TestPrecise` | 0 spread, 1000 studs | Every shot lands exactly on the crosshair. Try it in third person against a wall a few studs away: the bullet still lands on the crosshair even though the gun is off to one side of the camera. |

## Ammo and reload

| Weapon | What it tests | Expect |
| --- | --- | --- |
| `TestTinyMag` | 3 rounds, 5s reload | After 3 shots it stops by itself; holding the button on an empty gun does nothing and `Shooting` stays false. `R` takes 5s. Unequip mid-reload: no refill (ammo stays 0 when you re-equip). Press `R` twice quickly: only one reload. Equip, reload, unequip, re-equip, reload: the reload must not finish early. |
| `TestRefill` | `BULLETS` 5, `MAX_BULLETS` 30 | HUD starts at 5. After a reload it shows 30. |
| `TestNoReload` | `RELOAD = false` | Ammo never drops, and `R` does nothing. (This was not implemented before; it is now.) |

## Damage

| Weapon | What it tests | Expect (on `Dummy_Tough`) |
| --- | --- | --- |
| `TestLimbDamage` | Damage per body part | Head -50, torso -25, arm -10, leg -5, anything else (hats, accessories) -1. |
| `TestKiller` | 100 damage | `Dummy` dies in one hit; `Dummy_NoDamage` takes nothing. Two players on the same team: no damage while `FriendlyFire` is off, damage when it is on; different teams always damage. After a kill the hit sound and marker still work. |

## Hit and projectile types

| Weapon | What it tests | Expect |
| --- | --- | --- |
| `TestSphere` | Sphere cast, radius 2 | Shots that pass close to a dummy still hit it. |
| `TestShotgunDivided` | 12 pellets, damage divided | Point blank: total near 60 per click (5 per pellet). Never more than 60. |
| `TestShotgunPerPellet` | 12 pellets, full damage each | Point blank: up to 120 per click (10 per pellet). |
| `TestBounce` | RayBounce, 5 bounces | In a corridor the beam follows every ricochet. A dummy hit mid-bounce takes damage. |
| `TestSwiftCast` | SwiftCast, 250 studs/s | A yellow ball with a trail travels to the target. Damage on arrival. Visible to other clients. |
| `TestSwiftCastArc` | SwiftCast with gravity | A slow lobbed shot that drops. You must aim above a distant target. |
| `TestSwiftCastSphere` | SwiftCast sphere cast | Larger ball. Near misses hit. |
| `TestProjectilePlus` | The older projectile style | Projectile fires and damages. (Kept for comparison; not verified outside Studio.) |

## Robustness

| Weapon | What it tests | Expect |
| --- | --- | --- |
| `TestAnimated` | The only test weapon with animations | See **Animations** below. |
| `TestNoAnimations` | Every `ANIMATIONS` entry is `""` | Everything works. No errors in Output. (The other test weapons also use `""` until real animations exist.) |
| `TestUnknownType` | `GUNTYPE = "Laser"` (not implemented) | Behaves like Default. |
| `TestInvalid` | Broken data | Output shows `weapon data "TestInvalid" is invalid: ...` listing the problems. The tool does nothing and nothing errors. |

Also try a Tool with the `PekuGun` tag and no `WeaponData` attribute (expect a warning), and a
`WeaponData` attribute naming a module that does not exist (expect a warning).

## For every gun

* **Aim:** the bullet goes where the crosshair is, in first and third person, and while the camera is moving.
* **Die while holding a gun**, respawn, and equip again.
* **HUD:** the ammo count, name and hit marker update.
* **Output:** no errors or warnings during any of the above.

## Animations (use `TestAnimated` with two clients)

* **Equip, then unequip:** the idle animation starts on equip and **stops** on unequip, on both clients.
* **Stop firing:** the shooting animation stops on the other client soon after you stop (a single semi-auto shot still plays out fully).
* **Reload, then unequip mid-reload:** the reload animation stops.

## Lag compensation (needs two players and simulated latency)

Without latency there is nothing to compensate, so this cannot be seen on one machine. Use **Test > Clients and Servers**
with 2 players and add network lag (Studio Settings > Network > Incoming Replication Lag, about 0.2 to 0.3 seconds;
the setting's name can differ between Studio versions). Use `TestPrecise` (hitscan) for the shooter, and have the other
player strafe left and right at a steady speed.

1. **Off:** run `rollback false` in the Cmdr console. Aim at the strafing player's torso and fire. Shots land behind
   them, where they were a moment later.
2. **On:** run `rollback true` and repeat. Shots that were on target on your screen now hit.
3. **Walls still block:** stand the target behind a wall and shoot at where you see them. They must not be hit.
4. **Zones:** a hit on a lag-compensated *player* is either a head hit (head damage) or a torso hit. Arms and legs
   count as torso. Use `TestLimbDamage` on another player: head -50, anything else -25. Unregistered targets keep their
   per-limb damage, so `Dummy_Tough` still shows head -50, torso -25, arm -10, leg -5.
5. **NPCs:** tag a dummy `RollbackTarget` to lag-compensate it too. It then behaves like a player (head or torso only).
6. **Projectiles are not rewound.** `TestSwiftCast` and `TestProjectilePlus` hit current positions (a projectile
   travels in real time), with the same head and torso mapping for registered players.
7. **No errors in Output**, and a message `RollbackHitbox is not available` only if the submodule is missing.

Registering a character switches off `CanQuery` on all its parts except two hitboxes, so any other script that raycasts at
players now hits `HitboxBody` and `HitboxHead`. To see the hitboxes, set `DEBUG` in `lib/RollbackHitbox/src/Config.luau`.

## Aim protocol

The client sends its camera ray (a start position and a unit direction) and never an end point. The server works out
where the crosshair is pointing and where each bullet goes. To check it, fire while turning the camera quickly with
`TestHighRate` and `TestSwiftCast`: shots and projectiles should be spread along your sweep, not bunched.

## Automated checks

* `luau tests/run.luau` — `FireController` and `DamageRules` (22 tests).
* `luau tests/animator.luau` — animations are stopped, not just destroyed; `""` means none (12 tests).
* `luau tests/aim.luau` — `AimHistory` and `FireController.shotTimes`, including a model of the high fire rate problem (17 tests).
* `luau tests/rollback.luau` — the broad-phase maths, hit ordering and the shooter-clock tracking (19 tests).
* Every weapon in `WeaponData/` was run through `validateWeaponData`: all pass except `TestInvalid`, which fails with the messages above.
