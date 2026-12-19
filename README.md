# Vague
This is a gun engine for Roblox.

## Getting Started
To use this system, it is recommended to build this into an rbxm that unpacks itself once required.

Requirements: git, wally, rojo

To install dependencies
```bash
git submodule update --init --recursive
wally install
```

To build
```bash
rojo build build.project.json --output bin/Vague.rbxm
```

To use within Roblox Studio
```lua
local Vague = require(Vague) --Vague is a modulescript
```

## credits

Dr_Sinek for SwiftCast.
[Github Repository](https://github.com/Brawldude2/SwiftCast), [Devforum thread](https://devforum.roblox.com/t/swiftcast-simple-fast-and-easy-projectiles/4477145?u=pehqdev).

Barto for ProjectilePlus
[Devforum thread](https://devforum.roblox.com/t/projectile-an-all-in-one-projectile-system-10/3932599?u=pehqdev).

Snxw for RollbackHitbox.
[Github Repository](https://github.com/michaelvqq/RollbackHitbox), [Devforum thread](https://devforum.roblox.com/t/rollbackhitbox-server-authoritative-lag-compensation-for-roblox-shooters-open-source/4553295?u=pehqdev).

evaera for the cmdr wally package

Sleitnick for the signal and trove wally package