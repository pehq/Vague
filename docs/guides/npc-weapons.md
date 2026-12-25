# NPC weapons

`ServerWeaponSystem.Core.NpcGuns` is the server API for NPC-held weapons. It contains no pathfinding or target selection; your NPC controller decides when and where to shoot. Make one object per NPC.

```lua
local ServerScriptService = game:GetService("ServerScriptService")
local NpcGuns = require(ServerScriptService.ServerWeaponSystem.Core.NpcGuns)

local shooter = NpcGuns.new(npc) -- a non-player Model with a Humanoid
shooter:Equip(tool) -- tagged Tool with a WeaponData attribute

local function engage(targetPosition: Vector3)
    local gun = shooter:GetGun()
    if not gun then
        return -- not set up yet
    end
    if gun.Data.RELOAD and gun.Ammo <= 0 then
        shooter:Reload()
    else
        shooter:Fire(targetPosition) -- also updates aim while held
    end
end
```

## Methods

- `Equip(tool)` puts the Tool in the NPC's hands. Setup finishes a moment later.
- `GetGun()` returns the Gun, or `nil`. Read its state and signals; do not write to it.
- `Aim(target)` updates the aim without pulling the trigger.
- `Fire(target)` pulls the trigger. Semi and burst weapons fire once per call, no faster than `FIRERATE`.
- `Stop()` releases the trigger. A started burst finishes.
- `Reload()` reloads. NPCs never reload on their own.
- `Destroy()` stops firing and detaches the object from the NPC.
