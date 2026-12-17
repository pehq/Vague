# UI (React-Lua)

The whole UI is code in `src/ui`. There is nothing UI-related in the place file, so a fresh
clone gets the complete UI from Rojo. It is built with
[React-Lua](https://github.com/jsdotlua/react-lua) (`jsdotlua/react` and `jsdotlua/react-roblox` from Wally).

## Setup

1. `wally install` (adds React and ReactRoblox to `Packages/`).
2. `rojo serve` and sync. `src/ui` appears as `StarterPlayerScripts.VagueUI` (a LocalScript with modules under it).
3. In the place file, **delete the old `StarterGui.VagueFrontend`** (`UiHandler`, `MouseIcon`, `MobileSetup`
   and its frames). If you leave it, you get two HUDs and two mouse cursors.
4. When the old UI is gone, delete `GuiValuesAdapter` (and its use in `ClientMain.client.luau`) and the
   `GuiValues` folder in `ClientWeaponSystem`. Nothing reads them any more.

## Layout

```
src/ui/
  init.client.luau   creates the ScreenGui and mounts <App/>. Nothing else.
  Deps.luau          everything from outside src/ui (React, ClientState, Names, Controls), in one place
  Theme.luau         every color, font and size
  App.luau           root component: add screens and overlays here
  Logic/             pure functions, no Instances, tested in tests/ui.luau
  Hooks/             useClientState, useHit, useDevice, useActionBinding
  Components/        small reusable pieces (Bar)
  Hud/               what is shown while holding a gun: Hud, AmmoDisplay, WeaponInfo, Crosshair, MobileControls, MouseCursor
```

## Rules

1. **Data flows one way.** `ClientState` goes into components through `useClientState`. A component never
   reads tool attributes, and never fires a remote: input stays in `InputController`.
2. **Put decisions in `Logic/`**, as pure functions, and test them. Components only turn values into elements.
3. **Look and feel lives in `Theme`.** Do not write colors or font sizes in components.
4. **Anything that touches the outside world is an effect that cleans up after itself** (`useEffect` returning a
   cleanup function), like the mouse cursor and the touch button bindings.
5. **Shared numbers have one home.** The crosshair offsets are in `Names.Crosshair`, used by both the UI and
   `InputController`, so the crosshair is always drawn where touch and gamepad aiming points.

## Adding something

1. If it needs a decision (a threshold, a format, a choice), write it in `Logic/` and add tests to `tests/ui.luau`.
2. If it needs a value from the game, read it with `useClientState("Key")`. A new value goes into `ClientState`
   first (keys today: Equipped, Ammo, MaxAmmo, Reloading, Shooting, WeaponData, WeaponName, Description, FirstPerson).
3. Write the component in `Hud/` (or `Components/` if it is reusable) and add it to `Hud.luau` or `App.luau`.

## Not done yet

* **Damage numbers.** `DamageIndicator.client.luau` still draws them with BillboardGuis outside React. They can move
  into a component fed by `ClientState.Hit` (it carries damage, health, max health and the part that was hit).
* **Reload feedback** (a "RELOADING" label or progress) has no element yet; `useClientState("Reloading")` is ready.
* **Layout** is deliberately plain: pixel offsets and sizes are placeholders in the components and `Theme`.
  Responsive scaling (`UIScale`, safe areas for phones) is the next step.
* **Testing components.** `tests/ui.luau` covers the logic only. Components need Studio (or React-Lua's `act()` in
  a Studio test runner such as Jest-Lua).
