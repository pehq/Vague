--!strict

--[=[
@class DamageRules
Small, reusable predicates for weapon damage eligibility.
]=]
-- The pure part of the damage rules: who is allowed to hurt whom.
-- Takes plain values, so it is testable without a running game.

export type PlayerLike = {
	Neutral: boolean,
	Team: any,
}

local DamageRules = {}

-- True when `attacker` is allowed to damage `victim`.
-- Either side may be nil (an NPC, or a victim with no player); that is always allowed.
--[=[
Returns whether the attacker is permitted to damage the victim under the friendly-fire setting.
@param attacker any -- The attacker argument.
@param victim any -- The victim argument.
@param friendlyFire any -- The friendlyFire argument.
]=]
function DamageRules.canDamage(attacker: PlayerLike?, victim: PlayerLike?, friendlyFire: boolean): boolean
	if attacker == nil or victim == nil then
		return true
	end
	if attacker.Neutral or victim.Neutral then
		return true -- players without a team are nobody's teammate
	end
	if attacker.Team ~= victim.Team then
		return true
	end
	return friendlyFire -- teammates: only when friendly fire is switched on
end

-- A damage amount the server is willing to apply.
--[=[
Checks whether a damage amount is a valid finite, non-negative number.
@param amount any -- The amount argument.
]=]
function DamageRules.isValidAmount(amount: any): boolean
	return typeof(amount) == "number" and amount == amount and amount > 0 and amount < math.huge
end

return DamageRules
