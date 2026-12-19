local ServerScriptService = game:GetService("ServerScriptService")

local Rollback = require(ServerScriptService.ServerWeaponSystem.Core.Rollback)

return function(_context, enabled: boolean)
	local state = Rollback.setEnabled(enabled)

	if state then
		return "Lag compensation is ON"
	elseif enabled then
		return "Lag compensation is not available (RollbackHitbox did not load); it stays OFF"
	end
	return "Lag compensation is OFF"
end
