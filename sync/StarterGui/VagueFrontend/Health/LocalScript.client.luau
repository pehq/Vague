local RunService = game:GetService("RunService")

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local Humanoid = Character:FindFirstChildOfClass("Humanoid")

local DAMAGE_DURATION = .5

local Hum = nil
local damagedTime = 0
Hum = Humanoid.HealthChanged:Connect(function(num)
	print("changed")
	damagedTime = DAMAGE_DURATION
end)

LocalPlayer.CharacterAdded:Connect(function(char)
	Character = char
	Humanoid = char:FindFirstChildOfClass("Humanoid")
	
	Hum:Disconnect()
	Hum = Humanoid.HealthChanged:Connect(function(num)
		print("changed")
		damagedTime = DAMAGE_DURATION
	end)
end)

RunService.Heartbeat:Connect(function(dt)
	if damagedTime <= 0 then
		return
	end
	
	script.Parent.BackgroundColor3 = Color3.new(1,1,1):Lerp(Color3.new(1,0,0), (damagedTime / DAMAGE_DURATION))
	
	damagedTime -= dt
	if damagedTime <= 0 then
		damagedTime = 0
	end
end)