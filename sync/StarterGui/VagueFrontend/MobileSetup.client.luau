local Players = game:GetService("Players")

local MainGui = script.Parent
local MobileUi = MainGui.Mobile

local LocalPLayer = Players.LocalPlayer
local ClientWeaponSystem = LocalPLayer.PlayerScripts.ClientWeaponSystem
local Controls = ClientWeaponSystem.Controls

local ReloadBinding = Instance.new("InputBinding")
ReloadBinding.UIButton = MobileUi.Shoot
ReloadBinding.Parent = Controls.Shoot

local ReloadBinding = Instance.new("InputBinding")
ReloadBinding.UIButton = MobileUi.Reload
ReloadBinding.Parent = Controls.Reload

