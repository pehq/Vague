local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

local ScreenGui = script.Parent
local Configs = LocalPlayer.PlayerScripts.ClientWeaponSystem.GuiValues

local Vals = {}
for i, v:ValueBase in Configs:GetDescendants() do
	if not v:IsA("ValueBase") then
		continue
	end
	
	Vals[v.Name] = v
end

local UITree = {}
for i, v:Instance in ScreenGui:GetDescendants() do
	UITree[v.Name] = v
end

Vals.Ammo.Changed:Connect(function(v)
	UITree.FullAmmoText.Text = `{v}/{Vals.MaxAmmo.Value}`
	UITree.AmmoBarBody.Body.Amount.Size = UDim2.fromScale(math.clamp(v / Vals.MaxAmmo.Value, 0, 1), 1)
end)

ScreenGui.Enabled = Vals.Equipped.Value

Vals.Equipped.Changed:Connect(function(bool)
	ScreenGui.Enabled = bool
end)

Vals.WeaponName.Changed:Connect(function(str)
	UITree.WeaponName.Text = str
end)

Vals.Description.Changed:Connect(function(str)
	UITree.WeaponDescription.Text = str
end)

--Static Mouse
local tween:Tween? = nil
Vals.FirstPerson.Changed:Connect(function(bool)
	if tween ~= nil then
		tween:Cancel()
		tween:Destroy()
		tween = nil
	end
	
	local tarUDim = bool and UDim2.fromScale(.5,.5) or UDim2.fromScale(.5, .3)
	tween = TweenService:Create(ScreenGui.StaticMouse, TweenInfo.new(0.1, Enum.EasingStyle.Sine), {Position = tarUDim})
	tween:Play()
	
	tween.Completed:Once(function(state)
		if state ~= Enum.PlaybackState.Completed then
			return
		end
		
		tween = nil
	end)
end)

local db = false
Configs.Hit.Event:Connect(function()
	if db then
		return
	end
	db = true
	
	ScreenGui.StaticMouse.ImageColor3 = Color3.new(1,0,0)
	task.wait(.2)
	ScreenGui.StaticMouse.ImageColor3 = Color3.new(1,1,1)
	
	db = false
end)

 --Look for device changes
RunService.Heartbeat:Connect(function()
	ScreenGui.Mobile.Visible = UserInputService.TouchEnabled
	
	if UserInputService.MouseEnabled and not UserInputService.GamepadEnabled then
		ScreenGui.StaticMouse.Visible = false
	else
		ScreenGui.StaticMouse.Visible = true
	end
end)