# NPC weapons

`ServerWeaponSystem.NpcGuns` is the public server API for controlling NPC-held weapons. It contains no pathfinding or target-selection AI; your NPC controller decides when and where to aim.

Require it from a server Script:

```lua
local ServerScriptService = game:GetService("ServerScriptService")
local NpcGuns = require(ServerScriptService.ServerWeaponSystem.NpcGuns)
```

The NPC must be a living non-player `Model` with a `Humanoid`. Its Tool must be configured like a player weapon (including the gun tag and `WeaponData` attribute), and the server gun service must have started.

```lua
local function engage(npc: Model, tool: Tool, targetPosition: Vector3)
    if not NpcGuns.get(npc) then
        if not NpcGuns.equip(npc, tool) then
            return
        end
        -- Tool setup is event-driven; the gun may not be available immediately.
    end

    NpcGuns.aim(npc, targetPosition)
    NpcGuns.fire(npc, targetPosition)
end

local function disengage(npc: Model)
    NpcGuns.stop(npc)
end
```

## Methods

- `NpcGuns.equip(npc, tool)` asks the NPC Humanoid to equip the Tool. It returns `false` if the NPC is not a living non-player character. Gun configuration happens asynchronously through the tagged-Tool service, so poll `NpcGuns.get(npc)` or otherwise wait for setup before firing.
- `NpcGuns.get(npc)` returns the internal Gun controller once setup has completed, or `nil`.
- `NpcGuns.aim(npc, target)` updates the aim ray from the NPC's `Head`, falling back to `HumanoidRootPart`.
- `NpcGuns.fire(npc, target)` pulls the trigger. Automatic weapons continue while held; semi and burst weapons are rate-limited by the NPC helper and fire once per call.
- `NpcGuns.stop(npc)` releases the trigger. A burst already accepted by the firing controller is allowed to finish.
- `NpcGuns.reload(npc)` requests a reload. NPCs do not reload automatically.

`NpcGuns.get` exposes the underlying Gun object for observation (for example `Ammo`, `Reloading`, and its signals). Treat its internal state as owned by the weapon system; use the helper methods rather than changing fields directly.
