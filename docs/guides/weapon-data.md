# Weapon data

Weapon configuration modules return a table. The shared exported Luau type is `WeaponTypes.WeaponData`; the runtime validator is `Utils.validateWeaponData`.

## Required core fields

| Field | Meaning |
| --- | --- |
| `FIRERATE` | Shots per minute. |
| `RANGE` | Maximum shot range in studs. |
| `FIRE_COOLDOWN` | Minimum seconds between accepted trigger pulls. |
| `FIRETYPE` | `Auto`, `Semi`, or `Burst`. |
| `SPREAD` | Base angular spread in degrees. |
| `RELOAD` | Whether ammunition is limited and reloads are enabled. |
| `BULLETS` | Starting ammunition. |
| `MAX_BULLETS` | Ammunition restored by a reload. |
| `RELOAD_TIME` | Reload duration in seconds when reload is enabled. |
| `BODY_DAMAGE` | Damage values keyed by `Enum.Limb`; `Enum.Limb.Unknown` is required as the fallback. |
| `RAYCAST_TYPE` | `Ray` or `Sphere`. |
| `ANIMATIONS` | `Idle`, `Reload`, and `Shoot` asset IDs; use empty strings when an animation is absent. |

`BURST_SHOTS` optionally sets burst length; the firing controller defaults to three. `SPHERE_RAY_RADIUS` configures sphere casts.

## Firing styles

`GUNTYPE` selects a specialized firing style. The source includes `Default`, `Shotgun`, `RayBounce`, `ProjectilePlus`, and `SwiftCast` implementations. Optional fields used by those styles include:

- Shotgun: `BULLETS_PER_SHOT`, `PRIMARY_RANGE`, `SECONDARY_RANGE`, `SHOTGUN_SPREAD`, and `SHOTGUN_DAMAGE_MODE`.
- Ricochet: `MAX_BOUNCES`.
- Projectile styles: `LIFE_TIME`, `PROJECTILE_RADIUS`, `PROJECTILE_SPEED`, `PROJECTILE_LAUNCH_POWER`, and `PROJECTILE_GRAVITY`.

The validator checks core numeric fields and selected fields for `Shotgun`, `RayBounce`, and `SwiftCast`. It does not validate every optional field in the broader configuration table, so a successful validation is not a guarantee that every custom style-specific setting is meaningful.

## Example

```lua
return {
    NAME = "Example Rifle",
    FIRERATE = 600,
    RANGE = 1000,
    FIRE_COOLDOWN = 0.2,
    FIRETYPE = "Auto",
    SPREAD = 0.1,

    RELOAD = true,
    BULLETS = 30,
    MAX_BULLETS = 30,
    RELOAD_TIME = 2,

    BODY_DAMAGE = {
        [Enum.Limb.Unknown] = 10,
        [Enum.Limb.Head] = 25,
        [Enum.Limb.Torso] = 15,
    },

    RAYCAST_TYPE = "Ray",
    ANIMATIONS = {
        Idle = "",
        Reload = "",
        Shoot = "",
    },
}
```
