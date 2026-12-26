# Turrets and other shooters

`ServerWeaponSystem.Core.ShotEmitter` fires a weapon's shots from anything, with no Tool or Humanoid. Tag one or more Attachments inside your turret `VagueMuzzle`.

```lua
local ServerScriptService = game:GetService("ServerScriptService")
local ShotEmitter = require(ServerScriptService.ServerWeaponSystem.Core.ShotEmitter)

local emitter = ShotEmitter.new(turret, "TestAuto") -- optional third argument: owning Player

while turret.Parent do
    local target = findTarget() -- your code; returns a Vector3 or nil
    if target then
        emitter:Fire(target)
    end
    task.wait(60 / emitter.Data.FIRERATE)
end
```

- One `Fire` call is one shot (all pellets for a shotgun, one round for a burst weapon).
- There is no ammo, reload or fire-rate limit. Your code sets the pace.
- Shots are not lag compensated.
- With an owning Player, damage is credited to them and friendly fire applies.
