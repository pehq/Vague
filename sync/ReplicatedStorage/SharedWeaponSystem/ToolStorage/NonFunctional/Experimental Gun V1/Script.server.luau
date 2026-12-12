--This is a gun that can shoot over the 60 fps cap.
--This is somehting I have made in my spare time and will be
--repourposing it for here.
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local Tool = script.Parent

local FIRERATE =  60 -- shots per second 
local RANGE = 5000 --In studs
local FIRE_COOLDOWN = 0.2
local lastFired = tick()
local lastTriggered = tick()

local RayFilter = RaycastParams.new()
RayFilter.FilterType = Enum.RaycastFilterType.Exclude

local MouseTar = Vector3.zero
local LastMouseTar = Vector3.zero
local IsActivated = false
local fpscounter = 0
local t = tick()

-- Remote mouse event
Tool.Mouse.OnServerEvent:Connect(function(plr, pos)
	MouseTar = pos
end)

--Set shooting to true and fire.
Tool.Activated:Connect(function()
	if tick() - lastTriggered < FIRE_COOLDOWN then return end
	lastTriggered = tick()
	lastFired = tick() - (1 / FIRERATE)
	IsActivated = true
end)

Tool.Deactivated:Connect(function()
	IsActivated = false
end)

RunService.Heartbeat:Connect(function(dt)
	if not IsActivated then return end
	if not Tool.Parent:FindFirstChildOfClass("Humanoid") then return end

	local TimeSinceShot = tick() - lastFired
	local ShotsToFire = math.floor(TimeSinceShot / (1 / FIRERATE))
	if ShotsToFire <= 0 then return end

	for i = 1, ShotsToFire do
		fpscounter += 1 --Debug variable

		local alpha = i / ShotsToFire
		local tar = LastMouseTar:Lerp(MouseTar, alpha)

		RayFilter.FilterDescendantsInstances = {Tool.Parent} --filter owner's character
		local start = Tool.Handle:FindFirstChildOfClass("Attachment").WorldPosition
		local dir = (tar - start).Unit

		local RayRes = workspace:Raycast(start, dir * RANGE, RayFilter)
		local HitPos = RayRes and RayRes.Position or start + dir * RANGE

		 --Debug Part (causes lag if on)
		local Part = Instance.new("Part")
		Part.Anchored = true
		Part.CanCollide = false
		Part.CanQuery = false
		Part.CanTouch = false
		Part.Transparency = (i == ShotsToFire) and 0 or 0.7
		Part.Size = (i == ShotsToFire) and Vector3.one *1.1 or Vector3.one
		Part.Material = (i == ShotsToFire) and Enum.Material.Neon or Enum.Material.SmoothPlastic
		Part.Color = (i == ShotsToFire) and Color3.new(1,0,0) or Color3.new(0,1,0)
		Part.Position = HitPos
		Part.Parent = workspace
		Debris:AddItem(Part, 10)

		 --Play sound (reuse instead of clone) (TOO LOUD)
		local sound = Tool.Handle["Rubber band sling shot.wav"]:Clone()
		sound.PlayOnRemove = true
		sound.Parent = Tool.Handle
		sound:Play()
	end

	-- advance timer by exact intervals to prevent drift
	lastFired = lastFired + ShotsToFire * (1 / FIRERATE)
	LastMouseTar = MouseTar
	
end)

---- FPS counter (debug only) 
--RunService.Heartbeat:Connect(function()
--	if tick() - t < 1 then return end
--	warn(fpscounter)
--	fpscounter = 0
--	t = tick()
--end)
