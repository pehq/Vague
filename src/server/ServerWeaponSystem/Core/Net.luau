--!nonstrict
-- The only code that listens to the weapon remotes. It checks every argument,
-- rate-limits each player, and only then forwards the request to GunService.
-- It never touches ammo, reloads or damage itself.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SharedFolder = ReplicatedStorage:WaitForChild("SharedWeaponSystem")
local Names = require(SharedFolder.Modules.Names)
local RemoteAccess = require(SharedFolder.Modules.RemoteAccess)
local validateVector3 = require(SharedFolder.Utils.TypeValidation.validateVector3)
local validateNumber = require(SharedFolder.Utils.TypeValidation.validateNumber)

local Net = {}

-- Token buckets: a player may burst up to `burst` requests, then `rate` per second.
-- Starting points; tune them against real play.
local LIMITS = {
	[Names.Remotes.Shoot] = { rate = 30, burst = 15 },
	[Names.Remotes.Reload] = { rate = 5, burst = 3 },
	[Names.Remotes.Aim] = { rate = 90, burst = 30 }, -- the client sends up to 60 a second
}

local buckets: { [Player]: { [string]: { tokens: number, last: number } } } = {}

local function allow(player: Player, remoteName: string): boolean
	local limit = LIMITS[remoteName]
	local perPlayer = buckets[player]
	if not perPlayer then
		perPlayer = {}
		buckets[player] = perPlayer
	end

	local now = os.clock()
	local bucket = perPlayer[remoteName]
	if not bucket then
		bucket = { tokens = limit.burst, last = now }
		perPlayer[remoteName] = bucket
	end

	bucket.tokens = math.min(limit.burst, bucket.tokens + (now - bucket.last) * limit.rate)
	bucket.last = now

	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

-- A reported aim is the camera's ray: an origin and a direction. It is accepted if
-- both are real Vector3s, the direction is (close to) a unit vector, and the origin
-- is not absurdly far from the shooter. Returns the origin and the normalised
-- direction, or nil if anything is wrong.
local function readAim(player: Player, origin: any, direction: any): (Vector3?, Vector3?)
	if not validateVector3(origin) or not validateVector3(direction) then
		return nil, nil
	end

	local length = direction.Magnitude
	if length < 0.9 or length > 1.1 then
		return nil, nil
	end

	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil, nil
	end
	if (origin - root.Position).Magnitude > Names.MaxAimOriginDistance then
		return nil, nil
	end

	return origin, direction / length
end

-- A client timestamp is kept only if it is a number inside the allowed rewind window.
local function sanitizeTime(value: any): number?
	if value == nil or not validateNumber(value) then
		return nil
	end

	local now = workspace:GetServerTimeNow()
	return math.clamp(value, now - Names.MaxRewindSeconds, now)
end

-- `service` is GunService (passed in so this module has no hidden dependencies).
function Net.start(service)
	RemoteAccess.get(Names.Remotes.Shoot).OnServerEvent:Connect(function(player, keydown, origin, direction, clientTime)
		if not allow(player, Names.Remotes.Shoot) then
			return
		end
		if typeof(keydown) ~= "boolean" then
			return
		end

		-- A pull may carry the aim at the click: both an origin and a direction, or neither.
		local aimOrigin, aimDirection = nil, nil
		if origin ~= nil or direction ~= nil then
			aimOrigin, aimDirection = readAim(player, origin, direction)
			if not aimOrigin then
				return
			end
		end

		service.shoot(player, keydown, aimOrigin, aimDirection, sanitizeTime(clientTime))
	end)

	RemoteAccess.get(Names.Remotes.Reload).OnServerEvent:Connect(function(player, keydown)
		if not allow(player, Names.Remotes.Reload) then
			return
		end
		if keydown ~= true then
			return -- reload on press only; the release is ignored
		end

		service.reload(player)
	end)

	RemoteAccess.get(Names.Remotes.Aim).OnServerEvent:Connect(function(player, origin, direction, clientTime)
		if not allow(player, Names.Remotes.Aim) then
			return
		end

		local aimOrigin, aimDirection = readAim(player, origin, direction)
		if not aimOrigin then
			return
		end

		service.setAim(player, aimOrigin, aimDirection, sanitizeTime(clientTime))
	end)

	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
end

return Net
