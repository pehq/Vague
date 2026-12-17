# Weapon system refactor – what changed and how to apply it

This branch (`refactor/gun-modules`) implements the design in the *Vague Weapon
System – Current vs Proposed Design* document, using plain modules, **Signal**
and **Trove** (no ECS).

## Apply it

1. Merge the branch (or `git apply refactor.patch`).
2. `wally install` — `wally.toml` now also lists Trove. Packages land in
   `Packages/` and are mapped to `ReplicatedStorage.SharedWeaponSystem.Packages`
   by the project file you already have.
3. `rojo serve` and sync into your place. Nothing about the project file changes.
4. **Delete the old scripts from the place file by hand.** `ServerWeaponSystem` and
   `ClientWeaponSystem` use `$ignoreUnknownInstances`, so Rojo will *not* remove scripts
   that no longer exist in `src/`. If they stay, the old and new handlers both run
   and every shot is processed twice. Remove: `GunHandler`, `DamageHandler`,
   `PlayerMouseTargets`, `Rays` (server) and `InputHandler`, `InputMouseHandler`,
   `LocalGunHandler` (client).
5. Play-test with the checklist at the bottom.

`ServerDependencies/.gitkeep` is new: the project file maps that folder, and Git does not
track empty folders, so a fresh clone could not run `rojo serve`.

Non-script instances in the place file keep working untouched: `Remotes`
(Shoot, Reload, Mouse, DamageIndicator, UnreliableVFX), `Configuration.FriendlyFire`,
`GuiValues`, `Controls`, `Models`, the GUI. `RemoteAccess` uses them if they exist
and creates any that are missing, so a fresh place also works.

## New layout

```
src/server/ServerWeaponSystem/
  Scripts/Main.server.luau      wires everything together (replaces GunHandler + DamageHandler)
  Core/
    Net.luau                    validates + rate-limits remotes, forwards to GunService
    GunService.luau             finds guns (CollectionService), owns Gun objects, steps firing guns
    Gun.luau                    one gun: ammo, trigger, reload; fires Signals
    FireController.luau         PURE fire-rate + Semi/Auto/Burst state machine
    ShotPipeline.luau           style -> Resolve -> Damage for one firing step
    FiringStyles.luau           registry; loads every module in FiringStyle/ by name
    Damage.luau / DamageRules   TakeDamage + Hit/Killed Signals; DamageRules is PURE
    Presentation.luau           animations, sounds, VFX, tool attributes, hit indicator
  Shot/ Aim, Cast, Resolve      muzzle/aim/spread, ray+sphere casts, hit -> humanoid/limb
  FiringStyle/ Default, Shotgun, RayBounce, ProjectilePlus   each returns a list of Shots
src/shared/SharedWeaponSystem/
  Names.luau  RemoteAccess.luau  WeaponTypes.luau  Utils/validateWeaponData.luau
src/client/ClientWeaponSystem/
  Modules/ ClientState (Signals), InputController, GuiValuesAdapter
  Scripts/ClientMain.client.luau  (replaces InputMouseHandler + LocalGunHandler)
tests/run.luau                  plain-Luau tests: luau tests/run.luau
```

`Main.server.luau` lives in `Scripts/` rather than as `init.server.luau`: an `init`
script would turn the `ServerWeaponSystem` Folder into a Script and could make
Rojo recreate the folder (and its `Bindables` child) in your place file.

### Where Signal and Trove are used

* **Signal:** `Damage.Hit` / `Damage.Killed`; every `Gun` event (`StateChanged`,
  `TriggerChanged`, `Fired`, `ReloadStarted`, `ReloadEnded`, `OnEquip`, `OnUnequip`);
  `ClientState.Changed` / `ClientState.Hit`.
* **Trove:** one per `Gun` (its signals, connections, reload thread, and the
  Presentation hookups), a child Trove per equip (animation tracks), and the
  client's input and character watchers.

## Behaviour changes you should know about

| Change | Why |
| --- | --- |
| **Friendly fire is no longer inverted.** Teammates are blocked only when `FriendlyFire` is off. | Old check blocked *all* player damage when it was on. |
| **Shotgun damage is divided per pellet** (`SHOTGUN_DAMAGE_MODE`, default `"Divided"`). Set `"PerPellet"` on a weapon for the old full-damage-per-pellet behaviour. | The weapon data comments describe divided damage; the old code did not do it. Your AA-12 will now do about 1/20 of its old per-volley damage — retune `BODY_DAMAGE` or use `"PerPellet"` per gun. |
| **Shotgun primary pellet** uses `PRIMARY_RANGE` as a range and no spread. | The old code passed `PRIMARY_RANGE` (e.g. 55) to the spread function as *degrees*. |
| **Burst** fires `BURST_SHOTS` and always finishes once started, even if the trigger is released. | The old burst logic was marked broken. |
| **Reload race fixed.** Unequipping cancels the reload (no refill); a stale callback cannot end a newer reload. | Old `task.delay` callback ignored the unequip. |
| **Reload fires on press only** (release is ignored). | The old handler started a reload on any event. |
| `Default` and `RayBounce` now use `SPHERE_RAY_RADIUS` for sphere casts. | Default ignored it. |
| Hits on accessories count as hits on the character. | Old lookup used `hit.Parent`, which is the Accessory. |
| `PekuGun` tools are found with CollectionService when they enter a **Backpack or character**; tools in StarterGear/StarterPack are not configured. | Removes the per-player Backpack/StarterGear wiring and the join-order bug. |
| Remotes are validated and rate-limited (Shoot 30/s, Reload 5/s, aim 60/s; aim must be within 1500 studs of the shooter). | Anti-exploit; numbers are starting points in `Net.luau`. |
| `tool:SetAttribute("sad", ...)`, the FPS counter and the `Spread` attribute are gone. | Debug leftovers. |
| The reload sound is `RELOAD_SOUND` in weapon data, defaulting to the old asset id. | Was hardcoded and marked TEMPORARY. |

`Bindables.Damage` is still honoured: `Main.server.luau` forwards it to
`Damage.Apply` so other scripts do not break. Delete that block once nothing fires it.

## Not done on purpose

* **RollbackHitbox.** `Resolve.luau` is the single seam for it, and every shot
  already carries the client timestamp (`ctx.fireTime`). It is not wired in
  because it needs the head/body-vs-limb damage decision.
* **Weapon data typing.** `WeaponTypes.WeaponData` exists and
  `validateWeaponData` runs when a gun is configured, but the 30+ weapon modules
  are not annotated yet.
* **`ProjectilePlus` style** is ported but cannot be run in my sandbox; test it in Studio.

## Verification that was done

* `luau tests/run.luau`: 21 tests for `FireController` (Semi/Auto/Burst, cooldown,
  ammo limits, no mutation) and `DamageRules` (teams, friendly fire, NPCs).
* `Gun` run for real with the real Signal and Trove sources in a fake Roblox
  environment: 11 scenarios incl. the reload race, burst after release,
  mid-reload unequip, destroy (harness not included; it needs those sources).
* `luau-lsp analyze` against Roblox's API definitions: no errors in any new file.
* **Not** run inside Roblox. Use the checklist.

## Play-test checklist

- [ ] Equip each fire type: Semi (one shot per click), Auto (holds), Burst (3 shots).
- [ ] Reload; unequip mid-reload (no refill); re-equip and reload again.
- [ ] Empty the magazine while holding the trigger (stops by itself, can reload).
- [ ] Shotgun (check damage feels right), a Sphere-cast gun, a RayBounce gun, a projectile gun.
- [ ] Hit a teammate with `FriendlyFire` off and on; hit an NPC tagged `NoDamage`.
- [ ] Hit sound and HUD (ammo, name, hit marker) still update.
- [ ] Die while holding a gun; respawn; equip again.
- [ ] Two players shooting each other.

---

## Follow-up: animation fixes and SwiftCast

### Animations were never stopped (fixed)

`Presentation` only *destroyed* animation tracks on unequip and never called `Stop()`.
Animations played on the server replicate to every client, and a destroyed or looping
track can keep playing on the other clients. That produced both symptoms: the idle pose
stuck after unequipping, and the shoot animation stuck on other players after they
stopped firing.

The animation handling now lives in `Core/GunAnimator.luau`:

* **Idle** is stopped, then destroyed, on unequip.
* **Shoot** is stopped once the last shot's animation has played out after the trigger
  is released (so a single semi-auto shot still plays fully). Firing again cancels the
  pending stop.
* **Reload** is stopped when a reload is cancelled.
* `Destroy()` always stops every track *before* destroying it.

`tests/animator.luau` covers this (10 tests). I checked that they fail against the old
behaviour: removing the stop-on-destroy fails the idle test, and removing the
stop-after-release fails five shoot tests.

Run: `luau tests/animator.luau` and `luau tests/run.luau`.

### SwiftCast firing style

Set `GUNTYPE = "SwiftCast"` on a weapon. `ProjectilePlus` is unchanged and still
available as `GUNTYPE = "ProjectilePlus"`.

* **Server:** `FiringStyle/SwiftCast.luau` spawns an instance-less SwiftCast projectile
  (no part, cheap) per shot and applies damage in its `OnHit` through the same
  `ctx.damage` path as every other style (limb damage, friendly fire, signals).
* **Clients:** the style asks `Presentation` to broadcast `"SwiftCastProjectile"`, and
  `VFX/SwiftCastProjectile.luau` draws a cosmetic neon ball with a trail, using SwiftCast
  with a part on the client. It deals no damage and is removed when it hits or expires.
  It is picked up automatically by `VFXHandler`, which loads every module in `VFX/`.

Weapon data for a SwiftCast gun:

| Field | Meaning |
| --- | --- |
| `PROJECTILE_SPEED` | studs per second (required) |
| `LIFE_TIME` | seconds before it expires (default 5) |
| `RANGE` | studs it may travel |
| `PROJECTILE_GRAVITY` | fraction of `workspace.Gravity`; `0` is a straight line (default) |
| `RAYCAST_TYPE` / `SPHERE_RAY_RADIUS` | `"Sphere"` makes the projectile a sphere cast |
| `SPREAD` | degrees of random spread, as for every style |

Things to know:

* The cosmetic projectile is sent through the **unreliable** VFX remote, so a dropped
  packet means one shot with no visual (the damage still happens).
* The client's copy runs its own raycast, so under heavy lag it can visually stop a
  moment before or after the server's hit. Damage is always the server's.
* `ShotContext` gained `vfx(name, ...)` so a style can trigger client VFX without
  touching remotes; `Presentation.broadcast` is what it calls.
* I could not run SwiftCast or the new VFX module in a real Roblox session, so
  **test them in Studio** (one projectile at a wall, at a player, and with gravity).


---

## Follow-up: aim protocol, shots between frames, constant-typed animations

### The client sends a ray, not a point

`InputController` no longer raycasts. The `Mouse` (aim) and `Shoot` remotes now carry the camera
ray: a **start position and a unit direction**, never an end point:

* `Mouse(origin, direction, clientTime)` and `Shoot(keydown, origin?, direction?, clientTime?)`
* The server (`Net`) accepts the ray only if both are real vectors, the direction has a length of about 1,
  and the origin is within `Names.MaxAimOriginDistance` (150 studs) of the shooter's root part.
* `Aim.shot` (server) turns the ray into a bullet. It finds what the crosshair is over by raycasting along the
  ray from the muzzle's depth (so something behind the shooter cannot pull the aim backwards), then fires from
  the muzzle towards that point, with spread. This is the old "bullets land on the crosshair" behaviour, now decided by
  the server. If you would rather have bullets fly parallel to the camera ray (no convergence), that is a one-line
  change in `Aim.shot`.
* The shared `RayFilter` list used to be applied by the client; the server now applies it to the **aim** ray.
  Bullets still only skip the shooter, as before.

### Shots between frames

At 100 shots per second, 1 to 2 shots belong to every 60 Hz frame. The old code gave all of them one aim, so they
landed on the same point (120 of 200 shots in the model). Now every shot is placed at the moment it really happened:

* `FireController.shotTimes` gives each shot its true time (`lastFired + k * interval`).
* `AimHistory` keeps the recent aim samples and answers "where was the camera aiming at time t": interpolated between
  samples, continued for at most 80 ms past the newest one, and held when the shooter has stopped aiming.
* The muzzle is interpolated between the previous step and this one, so moving shooters do not stack shots on one spot.
* `SwiftCast` projectiles are caught up by the time since their shot (`StepProjectile`), so a burst of projectiles in
  one frame is spread along its path instead of starting at the muzzle.
* The client sends up to 60 aim samples a second (the server accepts 90).

`ShotContext` changed accordingly: `muzzle`, `aimFrom` and `aimTo` are gone. Styles call `Aim.shot(ctx, index, spread)`,
which returns the muzzle and bullet direction for that shot; `ctx.times`, `ctx.now`, `ctx.muzzleAt(i)` and `ctx.aimAt(i)`
are there for styles that need more.

### `ANIMATIONS` always has the same shape

`ANIMATIONS` is always `{ Idle = string, Reload = string, Shoot = string }`. An empty string means "no animation".
`validateWeaponData` enforces it, `GunAnimator` treats `""` as none, and the test weapons no longer use `false` or `{}`
to mean "no animations".

Tests: `luau tests/aim.luau` (17), `luau tests/animator.luau` (12), `luau tests/run.luau` (22).
