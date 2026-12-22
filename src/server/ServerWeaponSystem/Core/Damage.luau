--!nonstrict
-- Applies damage to humanoids and announces what happened.
--
-- Other code (kill feeds, scoreboards, the damage indicator) reacts through the
-- two signals instead of editing this module:
--   Damage.Hit    (attacker: Model?, victim: Humanoid, amount: number, part: BasePart?)
--   Damage.Killed (attacker: Model?, victim: Humanoid)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SharedFolder = ReplicatedStorage:WaitForChild("SharedWeaponSystem")
local Packages = ReplicatedStorage.Packages

local Signal = require(Packages.Signal)
local Names = require(SharedFolder.Scripts.Names)
local WeaponTypes = require(SharedFolder.Scripts.WeaponTypes)
local DamageRules = require(script.Parent.DamageRules)

type DamageRequest = WeaponTypes.DamageRequest

local Damage = {}
Damage.Hit = Signal.new()
Damage.Killed = Signal.new()

local settings = {
	-- Return true to let teammates hurt each other.
	friendlyFire = function(): boolean
		return false
	end,
	-- Return true to make a humanoid immune to guns.
	isProtected = function(humanoid: Humanoid): boolean
		local character = humanoid.Parent
		if humanoid:HasTag(Names.Tags.NoDamage) then
			return true
		end
		if character and character:HasTag(Names.Tags.NoDamage) then
			return true
		end
		-- Legacy rule from the old DamageHandler. Tag NPCs with "NoDamage" instead.
		local container = character and character.Parent
		return container ~= nil and container.Name == "NPCFolder"
	end,
}

-- Replace any of the settings above. Unspecified settings keep their defaults.
function Damage.configure(overrides: { friendlyFire: (() -> boolean)?, isProtected: ((Humanoid) -> boolean)? })
	if overrides.friendlyFire then
		settings.friendlyFire = overrides.friendlyFire
	end
	if overrides.isProtected then
		settings.isProtected = overrides.isProtected
	end
end

-- Returns true if damage was applied.
function Damage.Apply(request: DamageRequest): boolean
	local victim = request.victim
	local character = victim.Parent

	if not character or victim.Health <= 0 then
		return false
	end
	if not DamageRules.isValidAmount(request.amount) then
		return false
	end

	local attackerPlayer = if request.attacker then Players:GetPlayerFromCharacter(request.attacker) else nil
	local victimPlayer = Players:GetPlayerFromCharacter(character)
	if not DamageRules.canDamage(attackerPlayer, victimPlayer, settings.friendlyFire()) then
		return false
	end
	if settings.isProtected(victim) then
		return false
	end

	local healthBefore = victim.Health
	victim:TakeDamage(request.amount)

	Damage.Hit:Fire(request.attacker, victim, request.amount, request.part)
	if healthBefore > 0 and victim.Health <= 0 then
		Damage.Killed:Fire(request.attacker, victim)
	end

	return true
end

return Damage
