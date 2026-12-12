local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

--local CustomIcon = "rbxassetid://12719080327"
--local HitIcon = "rbxassetid://12719080396"

local Mouse_Icon = "rbxasset://textures/GunCursor.png"
local Reloading_Icon = "rbxasset://textures/GunWaitCursor.png"

local GuiVals = LocalPlayer.PlayerScripts.ClientWeaponSystem.GuiValues

local MainGui = script.Parent
local MouseImageLabel = MainGui.MouseIcon

--local function UpdateMouse()
--	local MousePos = UserInputService:GetMouseLocation()
--	print(UserInputService:GetMouseDelta())
--	MouseImageLabel.Position = UDim2.fromOffset(MousePos.X, MousePos.Y)
--end


--RunService:BindToRenderStep("VagueMouseIconUpdateLocation", Enum.RenderPriority.Input.Value + 1, UpdateMouse)

GuiVals.Equipped.Changed:Connect(function(val)
	UserInputService.MouseIcon = val and Mouse_Icon or ""
end)

local db = false
GuiVals.Hit.Event:Connect(function()
	if db then
		return
	end
	
	db = true
	UserInputService.MouseIcon = GuiVals.Equipped.Value and Mouse_Icon or ""	
	task.wait(2/60)
	db = false
	UserInputService.MouseIcon = GuiVals.Equipped.Value and Mouse_Icon or ""	
end)