# Architecture

## Server

`ServerWeaponSystem/Scripts/Main.server.luau` is the server composition root. It configures damage policy and starts:

- `Rollback`: records historical hitboxes for player characters and NPCs tagged for rollback.
- `Presentation`: relays animation, sound, and visual effects.
- `GunService`: discovers tagged Tools, creates Gun controllers, and steps only guns that are firing.
- `Net`: validates and routes player aim, fire, and reload requests.

`Core.Gun` owns one weapon's ammunition, reload state, trigger state, aim history, and signals. It delegates shot scheduling to `FireController` and shot execution to `ShotPipeline`.

## Shot pipeline

Firing styles construct shot descriptions from a `ShotContext`. The shot pipeline supplies per-shot muzzle and aim samples, filters, optional rollback access, damage, and VFX callbacks. Resolution handles world raycasts and character hits.

## Shared and client code

`SharedWeaponSystem` contains configuration data, shared types, tags/names, client-state adapters, input helpers, and local dependencies. Client scripts translate player input into server requests and render local presentation/UI. The server remains authoritative for firing cadence, ammunition, hit resolution, and damage.

## Lifecycle

A Tool is configured when tagged and placed in a usable holder (a Backpack or character). Equipping associates its Gun controller with the character. Unequipping cancels firing and reload activity. Destroying the Tool removes the controller and its signal connections.
