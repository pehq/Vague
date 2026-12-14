--!nonstrict
-- Everything a player sees, hears or reads about a gun: animations, sounds,
-- VFX, tool attributes and the hit indicator. Combat code never touches these;
-- this module only listens to a Gun's signals.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SharedFolder = ReplicatedStorage:WaitForChild("SharedWeaponSystem")
local Names = require(SharedFolder.Names)
local RemoteAccess = require(SharedFolder.RemoteAccess)
local Trove = require(SharedFolder.Packages.Trove)
local Aim = require(script.Parent.Parent.Shot.Aim)
local Damage = require(script.Parent.Damage)

-- Used when a weapon has no RELOAD_SOUND of its own (the old hardcoded sound).
local DEFAULT_RELOAD_SOUND = "rbxassetid://138084889"

-- Gun.StateChanged key -> tool attribute name.
local MIRRORED = {
	Ammo = Names.Attributes.Ammo,
	MaxAmmo = Names.Attributes.MaxAmmo,
	Shooting = Names.Attributes.Shooting,
	Reloading = Names.Attributes.Reloading,
	Equipped = Names.Attributes.Equipped,
}

local Presentation = {}

local function loadTrack(animator: Animator, assetId: string?, trove): AnimationTrack?
	if not assetId then
		return nil
	end

	local animation = trove:Add(Instance.new("Animation"))
	animation.AnimationId = assetId
	return trove:Add(animator:LoadAnimation(animation))
end

local function findAnimator(character: Model): Animator?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end

	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	return animator
end

-- Plays a sound once from `parent` and cleans it up. PlayOnRemove plays a sound
-- when it is destroyed, which works even for sounds that are not loaded yet.
local function playOneShot(parent: Instance, soundId: string)
	local sound = Instance.new("Sound")
	sound.SoundId = soundId
	sound.PlayOnRemove = true
	sound.Parent = parent

	if sound.IsLoaded then
		sound:Destroy()
	else
		sound:GetPropertyChangedSignal("IsLoaded"):Once(function()
			sound:Destroy()
		end)
	end
end

local function playShotSound(sound: Sound)
	if not sound.Looped then
		-- The sound may still be playing from the last shot, so play a copy.
		local copy = sound:Clone()
		copy.PlayOnRemove = true
		copy.Parent = sound.Parent
		copy:Destroy()
	elseif not sound.Playing then
		sound:Play()
	end
end

-- Sends the muzzle flash / tracer VFX for the shots of one step to every client.
-- Shots that share a vfx kind and group are sent in a single call.
local function sendVfx(gun, results)
	local muzzle = Aim.muzzleAttachment(gun.Tool)
	local remote = RemoteAccess.get(Names.Remotes.VFX)

	local order = {}
	local groups = {}

	for _, result in results do
		local vfx = result.shot.vfx
		if vfx == "MultiBeam" then
			remote:FireAllClients("MultiBeam", result.path, 1)
		elseif muzzle then
			local key = `{vfx}:{result.shot.group or 0}`
			local group = groups[key]
			if not group then
				group = { vfx = vfx, endpoints = {} }
				groups[key] = group
				table.insert(order, key)
			end
			table.insert(group.endpoints, result.path[#result.path])
		end
	end

	for _, key in order do
		local group = groups[key]
		if group.vfx == "Pewpews" then
			remote:FireAllClients("Pewpews", muzzle, group.endpoints, 10)
		elseif group.vfx == "ShotgunFire" then
			remote:FireAllClients("ShotgunFire", muzzle, group.endpoints, 1 / 10)
		end
	end
end

-- Hooks a gun's signals up to animations, sounds, VFX and tool attributes.
-- Everything is cleaned up with the gun (via its Trove).
function Presentation.attach(gun)
	local tool: Tool = gun.Tool
	local data = gun.Data
	local trove = gun.Trove

	tool:SetAttribute(Names.Attributes.Name, data.NAME or "Unnamed Gun")
	tool:SetAttribute(Names.Attributes.Description, data.DESCRIPTION or "")
	tool:SetAttribute(Names.Attributes.Ammo, gun.Ammo)
	tool:SetAttribute(Names.Attributes.MaxAmmo, gun.MaxAmmo)
	tool:SetAttribute(Names.Attributes.Shooting, gun.Shooting)
	tool:SetAttribute(Names.Attributes.Reloading, gun.Reloading)
	tool:SetAttribute(Names.Attributes.Equipped, gun:IsEquipped())

	trove:Connect(gun.StateChanged, function(key, value)
		local attribute = MIRRORED[key]
		if attribute then
			tool:SetAttribute(attribute, value)
		end
	end)

	-- Animation tracks and sounds only exist while the gun is equipped.
	local equipTrove = trove:Add(Trove.new())
	local tracks = {}
	local shotSound: Sound? = nil

	trove:Connect(gun.OnEquip, function(character)
		equipTrove:Clean()
		tracks = {}

		local animations = data.ANIMATIONS
		local animator = animations and findAnimator(character)
		if animator then
			tracks.Idle = loadTrack(animator, animations.Idle, equipTrove)
			tracks.Shoot = loadTrack(animator, animations.Shoot, equipTrove)
			tracks.Reload = loadTrack(animator, animations.Reload, equipTrove)

			if tracks.Idle then
				tracks.Idle.Looped = true
				tracks.Idle:Play()
			end
			if tracks.Shoot then
				tracks.Shoot.Looped = false
			end
			if tracks.Reload then
				tracks.Reload.Looped = false
			end
		end

		local handle = tool:FindFirstChild("Handle")
		shotSound = handle and handle:FindFirstChildOfClass("Sound")
	end)

	trove:Connect(gun.OnUnequip, function()
		equipTrove:Clean()
		tracks = {}
		shotSound = nil
	end)

	trove:Connect(gun.TriggerChanged, function(held)
		-- A looping gunfire sound runs for as long as the trigger is held.
		if shotSound and shotSound.Looped then
			if held then
				shotSound:Play()
			else
				shotSound:Stop()
			end
		end
	end)

	trove:Connect(gun.Fired, function(_shots, results)
		if tracks.Shoot then
			tracks.Shoot:Play()
		end
		if shotSound then
			playShotSound(shotSound)
		end
		sendVfx(gun, results)
	end)

	trove:Connect(gun.ReloadStarted, function(duration)
		local track = tracks.Reload
		if track and track.Length > 0 and duration > 0 then
			track:Play(0, 1, track.Length / duration) -- stretch the animation to the reload time
		end

		local handle = tool:FindFirstChild("Handle")
		if handle then
			playOneShot(handle, data.RELOAD_SOUND or DEFAULT_RELOAD_SOUND)
		end
	end)
end

-- Tells a shooter's client that their shot landed (drives the hit sound and marker).
-- Call once at startup.
function Presentation.start()
	local indicator = RemoteAccess.get(Names.Remotes.DamageIndicator)

	Damage.Hit:Connect(function(attacker: Model?, victim: Humanoid, amount: number, part: BasePart?)
		local player = attacker and Players:GetPlayerFromCharacter(attacker)
		if player then
			indicator:FireClient(player, amount, victim.Health, victim.MaxHealth, part)
		end
	end)
end

return Presentation
