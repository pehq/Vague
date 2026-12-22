--Uses localTransparency Based on the head.

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local SharedGunSys = ReplicatedStorage.SharedWeaponSystem

local ClientState = require(SharedGunSys.Scripts.ClientState)

local function Update()
	if LocalPlayer.Character == nil then
		ClientState.setFirstPerson(false)
		return
	end
	
	local Head:BasePart = LocalPlayer.Character:FindFirstChild("Head")
	
	if not Head then
		ClientState.setFirstPerson(false)
		return
	end
	
	if Head.LocalTransparencyModifier == 1 then
		ClientState.setFirstPerson(true)
		return
	end
	
	ClientState.setFirstPerson(false)
	return
end

--Its 298 to account for the LocalTransparency Setter that runs at 299
RunService:BindToRenderStep("CheckFirstPerson", Enum.RenderPriority.Character.Value - 2, Update)