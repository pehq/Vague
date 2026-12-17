--!nonstrict
-- Entry point for the UI. It creates the ScreenGui and hands it to React; everything
-- that is drawn lives in the components under this script. There is no UI in the
-- place file: this folder is the whole UI.

local Players = game:GetService("Players")

local Deps = require(script.Deps)
local App = require(script.App)
local React = Deps.React
local ReactRoblox = Deps.ReactRoblox

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "VagueUI"
screenGui.ResetOnSpawn = false -- the UI does not depend on the character
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local root = ReactRoblox.createRoot(screenGui)
root:render(React.createElement(App))
