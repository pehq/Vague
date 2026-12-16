-- This is a script you would create in ServerScriptService, for example
const ServerScriptService = game:GetService("ServerScriptService")
const Cmdr = require(ServerScriptService.ServerWeaponSystem.ServerDependencies.cmdr) -- e.g. ServerScriptService.Packages.Cmdr

Cmdr.Registry:RegisterDefaultCommands() -- Optional: This loads the default set of commands that Cmdr comes with.
-- Cmdr.Registry:RegisterCommandsIn(ServerScriptService.CmdrCommands) -- Optional: Register commands from your own folder.
-- You can also register types or hooks here: read on or check the API reference!

Cmdr.Registry:RegisterCommandsIn(script.Commands)
Cmdr.Registry:RegisterHooksIn(script.Hooks)