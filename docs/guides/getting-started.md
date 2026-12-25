# Getting started

## Installation layout

The repository's `src` tree is arranged for Roblox services:

| Source directory | Intended Roblox location |
| --- | --- |
| `src/shared/SharedWeaponSystem` | `ReplicatedStorage.SharedWeaponSystem` |
| `src/client/ClientWeaponSystem` | `StarterPlayer.StarterPlayerScripts.ClientWeaponSystem` |
| `src/server/ServerWeaponSystem` | `ServerScriptService.ServerWeaponSystem` |
| `src/ui` | `StarterPlayer.StarterPlayerScripts` |
| `src/character` | `StarterPlayer.StarterCharacterScripts` |

The `src/init.luau` model-packaging script moves these folders and the bundled assets/packages into their expected services when required. It expects the corresponding `assets`, `Packages`, and `ServerPackages` folders to be present in the packaged model.

## Runtime entry points

- `ServerWeaponSystem/Scripts/Main.server.luau` starts rollback registration, presentation, the gun service, and network handling.
- Client scripts under `ClientWeaponSystem/Scripts` handle local input, first-person presentation, and damage indicators.
- Shared modules provide names, weapon types, input/state adapters, validation, and weapon data.

The server entry point configures friendly fire from `SharedWeaponSystem.Configuration.FriendlyFire` when that value exists. Without it, the default damage policy disallows teammate damage.

## Tool configuration

A usable weapon is a Roblox `Tool` tagged with the gun tag defined in `SharedWeaponSystem.Scripts.Names`, and it must identify its weapon-data module through the `WeaponData` attribute. The server service waits for tagged Tools to enter a Backpack or character before configuring them.

Weapon data modules live under `SharedWeaponSystem.WeaponData`. See [Weapon data](weapon-data.md) for the fields checked by the validator.
