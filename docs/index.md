# Vague

Vague is a Roblox weapon system organized into client, server, and shared modules. The server owns weapon state, firing cadence, shot resolution, and damage; clients provide input and render presentation.

## Documentation map

- [Getting started](guides/getting-started.md) — project placement and startup responsibilities.
- [Weapon data](guides/weapon-data.md) — configuration fields and firing modes.
- [NPC weapons](guides/npc-weapons.md) — controlling NPC-held Tools from server AI.
- [Architecture](guides/architecture.md) — server, client, and shared responsibilities.
- [Telemetry](guides/telemetry.md) — event queue and hook behavior.

## API reference

The source API pages are generated from Moonwave annotations in `src/`. The most useful entry points are `NpcGuns`, `ShotEmitter`, `GunService`, `Gun`, `FireController`, `Damage`, and `WeaponTypes`.
