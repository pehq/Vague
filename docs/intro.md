# Vague documentation

Vague is a Roblox weapon system organized into client, server, and shared modules. The server owns weapon state, firing cadence, shot resolution, and damage; clients provide input and render presentation.

Use the guides below to install and configure the system, integrate NPC weapons, and understand its runtime architecture.

- [Getting started](guides/getting-started.md) — project placement and startup responsibilities.
- [Weapon data](guides/weapon-data.md) — configuration fields and firing modes.
- [NPC weapons](guides/npc-weapons.md) — controlling NPC-held Tools from server AI.
- [Architecture](guides/architecture.md) — server, client, and shared responsibilities.
- [Telemetry](guides/telemetry.md) — event queue and hook behavior.

The API reference is generated from the documentation annotations in the Luau source. Start with `NpcGuns`, `ShotEmitter`, `GunService`, `Gun`, `FireController`, `Damage`, and `WeaponTypes`.
