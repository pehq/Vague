local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Player = Players.LocalPlayer
local Mouse = Player:GetMouse()

local Tool = script.Parent

local Char = Tool.Parent
local TarPos = Vector3.zero

--Uses only one attachment that tracks where the mouse is being aimed at.
local TarAtt = Instance.new("Attachment")
TarAtt.CFrame = CFrame.identity
TarAtt.Parent = workspace.Terrain

--Uses only one beam that turns on and off.
local Beam = Instance.new("Beam")
Beam.FaceCamera = true
Beam.Width0 = 0.5
Beam.Width1 = 0.5
Beam.Color = ColorSequence.new(Color3.new(1,0.1,0.5))
Beam.Attachment0 = Tool:WaitForChild("Handle", 60):FindFirstChildOfClass("Attachment")
Beam.Attachment1 = TarAtt
Beam.Enabled = false
Beam.Parent = workspace.Terrain


RunService.Heartbeat:Connect(function()
	local newPos = Mouse.Hit.Position
	local roundPos = Vector3.new(math.round(newPos.X * 1000),math.round(newPos.Y * 1000),math.round(newPos.Z * 1000)) / 1000
	if TarPos == roundPos then
		return
	end
	
	--Everytime the mouse changes position, update that position to server
	Tool.Mouse:FireServer(newPos)
	
	TarPos = roundPos
	
	TarAtt.CFrame = CFrame.new(Mouse.Hit.Position)
end)

Tool.Activated:Connect(function()
	Beam.Enabled = true
end)

Tool.Deactivated:Connect(function()
	Beam.Enabled = false
end)